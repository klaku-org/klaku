import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_files/src/data/services/android_opener.dart';
import 'package:klaku_files/src/data/services/app_source.dart';
import 'package:klaku_files/src/data/services/environment.dart';
import 'package:klaku_files/src/data/services/opener.dart';
import 'package:klaku_files/src/data/services/wallpaper.dart';
import 'package:klaku_files/src/domain/app.dart';
import 'package:klaku_files/src/domain/entry.dart';
import 'package:klaku_files/src/ui/folder/folder_view_model.dart';
import 'package:klaku_files/src/ui/home/home_view_model.dart';

/// Fake phone apps: records launches and can report a change.
class _Apps implements AppSource {
  final installed = <InstalledApp>[
    const InstalledApp(id: 'org.example.podcasts/.Podcasts', label: 'Podcasts'),
    const InstalledApp(id: 'org.example.camera/.Camera', label: 'Camera'),
    const InstalledApp(id: 'org.example.calculator/.Calculator', label: 'Calculator'),
    const InstalledApp(id: 'org.example.maps/.Maps', label: 'Maps'),
  ];
  final started = <String>[];
  final _changes = StreamController<void>.broadcast();

  void change() => _changes.add(null);

  @override
  Future<List<InstalledApp>> apps() async => [...installed];

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<void> launch(String id) async {
    if (!installed.any((a) => a.id == id)) throw OpenFailure('$id is not installed.');
    started.add(id);
  }
}

/// A fake phone wallpaper: an image, and a way to report a change.
class _Wallpaper implements Wallpaper {
  ImageProvider? picture = MemoryImage(Uint8List(1));
  final _changes = StreamController<void>.broadcast();

  void change(ImageProvider? to) {
    picture = to;
    _changes.add(null);
  }

  @override
  Future<ImageProvider?> read() async => picture;

  @override
  Stream<void> get changes => _changes.stream;
}

/// A fake opener that records the files handed to other apps.
class _Files implements Opener {
  final opened = <String>[];

  @override
  Future<void> open(String path) async => opened.add(path);
}

void main() {
  late _Apps apps;
  late _Files files;
  late _Wallpaper wallpaper;
  late StreamController<void> home;
  late FilesEnvironment environment;
  late HomeViewModel vm;
  late List<FilesNotice> notices;

  setUp(() async {
    apps = _Apps();
    files = _Files();
    wallpaper = _Wallpaper();
    home = StreamController<void>();
    final sample = await FilesEnvironment.sample();
    environment = FilesEnvironment(
      home: sample.home,
      files: sample.files,
      trash: sample.trash,
      places: sample.places,
      settings: sample.settings,
      opener: AndroidOpener(fs: sample.files.fs, files: files, apps: apps),
      desktop: '${sample.home}/Documents/Desktop',
      apps: apps,
      homePresses: home.stream,
      wallpaper: wallpaper,
      klaku: sample.klaku,
    );
    vm = HomeViewModel(environment);
    notices = [];
    vm.notices.listen(notices.add);
    await vm.start();
  });

  tearDown(() => vm.dispose());

  test('home is the desktop folder, made where there is none, and every app by name', () async {
    expect(await environment.files.fs.directory(environment.desktop!).exists(), isTrue);
    expect(vm.state.desktop.entries, isEmpty);
    expect([for (final a in vm.state.apps) a.label], ['Calculator', 'Camera', 'Maps', 'Podcasts']);
  });

  test('a search finds the apps with a word that starts with it', () {
    vm.search('ca');
    expect([for (final a in vm.state.apps) a.label], ['Calculator', 'Camera']);
  });

  test('an app pinned is a file on the desktop that starts it, and pinned once', () async {
    final maps = apps.installed.last;
    await vm.pin(maps);
    final entry = vm.state.desktop.entries.single as AppEntry;
    expect((entry.name, entry.label, entry.android), ('Maps.desktop', 'Maps', maps.id));
    expect(vm.state.isPinned(maps), isTrue);
    await pumpEventQueue();
    expect(notices.last, isA<Pinned>().having((n) => n.app, 'app', 'Maps'));

    await vm.desktop.open(entry);
    expect(apps.started, [maps.id]);
  });

  test('an app gone since it was pinned says so when opened', () async {
    final maps = apps.installed.removeLast();
    await vm.pin(maps);
    await vm.desktop.open(vm.state.desktop.entries.single);
    await pumpEventQueue();
    expect(apps.started, isEmpty);
    expect(notices.last, isA<CouldNotOpen>().having((n) => n.name, 'name', 'Maps.desktop'));
  });

  test('a folder on home opens in the file manager, not over home', () async {
    await vm.desktop.newFolder('Photos');
    final folder = vm.state.desktop.entries.single;
    await vm.open(folder);
    expect(files.opened, ['${environment.desktop}/Photos']);
    expect(vm.desktop.store.path, environment.desktop);
  });

  test('apps changing are read again', () async {
    apps.installed.add(const InstalledApp(id: 'org.example.clock/.Clock', label: 'Clock'));
    apps.change();
    await pumpEventQueue();
    expect([for (final a in vm.state.apps) a.label], contains('Clock'));
  });

  test('the wallpaper is behind home, and read again as it changes', () async {
    expect(vm.state.wallpaper, wallpaper.picture);
    final next = MemoryImage(Uint8List(2));
    wallpaper.change(next);
    await pumpEventQueue();
    expect(vm.state.wallpaper, next);
    wallpaper.change(null);
    await pumpEventQueue();
    expect(vm.state.wallpaper, isNull);
  });

  test('transparency is Klaku\'s setting, turned off and on for every app', () async {
    await pumpEventQueue();
    expect(vm.state.transparency, isTrue);
    vm.setTransparency(false);
    expect(vm.state.transparency, isFalse);
    expect(environment.klaku.get(KlakuPrefs.transparency), isFalse);
  });

  test('the Home button puts the search away and asks for the desktop', () async {
    final toDesktop = expectLater(vm.toDesktop, emits(null));
    vm.search('ca');
    home.add(null);
    await toDesktop;
    expect(vm.state.query, isEmpty);
  });

  test('the desktop\'s commands are home\'s, with the installed apps\'', () async {
    await vm.start();
    final commands = {for (final command in vm.commands) command.id: command};
    expect(commands.keys, containsAll(['folder', 'trash', 'apps', 'launch', 'pin']));
    final listed = (await commands['apps']!({}))! as List;
    expect([for (final app in listed) (app as Map)['name']], contains('Camera'));
    await commands['launch']!({'app': 'app:org.example.camera/.Camera'});
    expect(apps.started, ['org.example.camera/.Camera']);
    await expectLater(commands['launch']!({'app': 'nothing'}), throwsA(isA<CommandError>()));
  });
}

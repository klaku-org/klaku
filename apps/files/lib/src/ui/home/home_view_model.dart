import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import '../../data/repositories/app_catalog.dart';
import '../../data/services/desktop_file.dart';
import '../../data/services/environment.dart';
import '../../domain/app.dart';
import '../../domain/entry.dart';
import '../folder/folder_view_model.dart';
import '../strings.dart';
import 'home_state.dart';

/// Files as a phone's home screen: the desktop folder, handled like any folder,
/// and the installed apps, which can be searched, launched and pinned to the
/// desktop as files that launch them.
///
/// Its notices are messages for the person, as they occur: the desktop's and
/// home's own.
class HomeViewModel extends KViewModel<FilesNotice> {
  HomeViewModel(this.environment) : desktop = FolderViewModel(environment), _catalog = AppCatalog(environment.apps) {
    desktop.addListener(notifyListeners);
    _desktopNotices = desktop.notices.listen(tell);
    environment.klaku.watch(KlakuPrefs.transparency).addListener(notifyListeners);
    _catalog.addListener(_appsChanged);
    _home = environment.homePresses.listen((_) {
      search('');
      _toDesktop.add(null);
    });
  }

  final FilesEnvironment environment;

  /// The open desktop folder and operations on it.
  final FolderViewModel desktop;

  final AppCatalog _catalog;
  late final StreamSubscription<void> _home;
  final _toDesktop = StreamController<void>.broadcast();
  late final StreamSubscription<FilesNotice> _desktopNotices;
  var _query = '';
  ImageProvider? _wallpaper;
  StreamSubscription<void>? _wallpaperChanges;

  /// Emits whenever home should return to the desktop: when the Home button is
  /// pressed while home is showing.
  Stream<void> get toDesktop => _toDesktop.stream;

  /// The apps with a word in their name starting with the search text, sorted
  /// by name: "ca" matches Calculator and Camera, but not Podcasts.
  List<InstalledApp> get found {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _catalog.apps;
    return [
      for (final app in _catalog.apps)
        if (app.label.toLowerCase().split(RegExp(r'\s+')).any((word) => word.startsWith(query))) app,
    ];
  }

  HomeState get state => HomeState(
    desktop: desktop.state,
    apps: found,
    query: _query,
    wallpaper: _wallpaper,
    transparency: environment.klaku.get(KlakuPrefs.transparency),
  );

  /// Creates the desktop folder if missing, opens it, and reads the installed
  /// apps.
  @override
  Future<void> start() async {
    final path = environment.desktop!;
    await environment.files.fs.directory(path).create(recursive: true);
    _wallpaperChanges ??= environment.wallpaper.changes.listen((_) => unawaited(_readWallpaper()));
    await Future.wait([desktop.startAt(path), _catalog.load(), _readWallpaper()]);
  }

  // The apps changed, or were read: the desktop again, for its apps' icons.
  void _appsChanged() {
    unawaited(desktop.store.reload());
    notifyListeners();
  }

  /// Re-reads the wallpaper, keeping the previous one if it can't be read.
  Future<void> _readWallpaper() async {
    try {
      _wallpaper = await environment.wallpaper.read();
    } on PlatformException {
      return;
    }
    notifyListeners();
  }

  /// Enables or disables frosted surfaces in every Klaku app.
  void setTransparency(bool on) => environment.klaku.set(KlakuPrefs.transparency, on);

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  /// Opens a desktop item in the app that handles it. A folder opens in the
  /// file manager, as when Files is opened from the app list, rather than on
  /// top of home.
  Future<void> open(Entry entry) async {
    if (entry is! FolderEntry) return desktop.open(entry);
    try {
      await environment.opener.open(desktop.store.pathOf(entry.name));
    } on Exception catch (e) {
      tell(CouldNotOpen(entry.name, '$e'));
    }
  }

  Future<void> launch(InstalledApp app) async {
    try {
      await _catalog.launch(app);
    } on Exception catch (e) {
      tell(CouldNotStart(app.label, '$e'));
    }
  }

  /// Pins [app] to the desktop, as a file that launches it.
  Future<void> pin(InstalledApp app) async {
    try {
      await desktop.store.newApp(DesktopFile.forAndroid(name: app.label, component: app.id));
      tell(Pinned(app.label));
    } on Exception catch (e) {
      tell(CouldNotPin(app.label, '$e'));
    }
  }

  static const _app = EntityArg('app', 'app', 'An app installed on the phone.');

  /// [args]' app, or a [CommandError] if none is installed by its id.
  InstalledApp _appOf(CommandArgs args) {
    final id = args(_app);
    return _catalog.apps.where((app) => app.id == id).firstOrNull ?? (throw CommandError('No app $id is installed'));
  }

  /// The desktop folder's commands, and the installed apps'.
  @override
  List<AppCommand> get commands => [
    ...desktop.commands,
    AppCommand(
      id: 'apps',
      description: 'The apps installed on the phone, by name.',
      label: (context) => stringsOf(context).apps,
      effect: CommandEffect.read,
      result: {'type': 'array', 'items': AppEntity.schema('app')},
      run: (_) => [for (final app in _catalog.apps) AppEntity(kind: 'app', id: app.id, name: app.label).toJson()],
    ),
    AppCommand(
      id: 'launch',
      description: 'Starts an installed app.',
      label: (context) => stringsOf(context).launch,
      effect: CommandEffect.change,
      arguments: const [_app],
      run: (args) => launch(_appOf(args)),
    ),
    AppCommand(
      id: 'pin',
      description: 'Puts an installed app on the home screen, as a file on the desktop that starts it.',
      label: (context) => stringsOf(context).pinToHome,
      effect: CommandEffect.change,
      arguments: const [_app],
      run: (args) => pin(_appOf(args)),
    ),
  ];

  @override
  void dispose() {
    desktop.removeListener(notifyListeners);
    desktop.dispose();
    _catalog.removeListener(_appsChanged);
    _catalog.dispose();
    _desktopNotices.cancel();
    _home.cancel();
    _wallpaperChanges?.cancel();
    environment.klaku.watch(KlakuPrefs.transparency).removeListener(notifyListeners);
    _toDesktop.close();
    super.dispose();
  }
}

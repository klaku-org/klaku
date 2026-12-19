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
import 'home_state.dart';

/// Files as a phone's home: the desktop folder at work, as any folder is,
/// and the apps installed, which are found by a search, started, and put
/// on the desktop as files that start them.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this.environment) : desktop = FolderViewModel(environment), _catalog = AppCatalog(environment.apps) {
    desktop.addListener(notifyListeners);
    _catalog.addListener(_appsChanged);
    _home = environment.homePresses.listen((_) {
      search('');
      _toDesktop.add(null);
    });
  }

  final FilesEnvironment environment;

  /// The desktop folder, open: what is done to what is on it.
  final FolderViewModel desktop;

  final AppCatalog _catalog;
  late final StreamSubscription<void> _home;
  final _toDesktop = StreamController<void>.broadcast();
  final _notices = StreamController<FilesNotice>.broadcast();
  StreamSubscription<FilesNotice>? _desktopNotices;
  var _query = '';
  ImageProvider? _wallpaper;
  StreamSubscription<void>? _wallpaperChanges;
  StreamSubscription<KlakuSettings>? _klakuChanges;
  var _klaku = KlakuSettings.defaults;

  SettingsSource get _settings => environment.klaku ?? SettingsSource.platform();

  /// What to tell the person, as it happens: the desktop's, and home's.
  Stream<FilesNotice> get notices => _notices.stream;

  /// An event each time home should show the desktop again: the Home
  /// button pressed while home is showing.
  Stream<void> get toDesktop => _toDesktop.stream;

  /// The apps with a word in their name that starts with the query, by
  /// name: "ca" finds Calculator and Camera, not Podcasts.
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
    transparency: _klaku.transparency,
  );

  /// Makes the desktop folder where there is none, opens it, and reads the
  /// apps.
  Future<void> start() async {
    _desktopNotices = desktop.notices.listen(_tell);
    final path = environment.desktop!;
    await environment.files.fs.directory(path).create(recursive: true);
    _wallpaperChanges = environment.wallpaper.changes.listen((_) => unawaited(_readWallpaper()));
    _klakuChanges = _settings.watch().listen((settings) {
      _klaku = settings;
      notifyListeners();
    });
    await Future.wait([desktop.startAt(path), _catalog.load(), _readWallpaper()]);
  }

  // The apps changed, or were read: the desktop again, for its apps' icons.
  void _appsChanged() {
    unawaited(desktop.store.reload());
    notifyListeners();
  }

  /// The picture behind home, again; as it was where it cannot be read.
  Future<void> _readWallpaper() async {
    try {
      _wallpaper = await environment.wallpaper.read();
    } on PlatformException {
      return;
    }
    notifyListeners();
  }

  /// Lets surfaces be frosted, or not, in every Klaku app.
  Future<void> setTransparency(bool on) => _settings.write(_klaku.copyWith(transparency: on));

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  /// Opens what is on the desktop in the app made for it: a folder too, in
  /// the file manager, as Files from the apps opens, not over home.
  Future<void> open(Entry entry) async {
    if (entry is! FolderEntry) return desktop.open(entry);
    try {
      await environment.opener.open(desktop.store.pathOf(entry.name));
    } on Exception catch (e) {
      _tell(FilesNotice('Could not open ${entry.name}: $e'));
    }
  }

  Future<void> launch(InstalledApp app) async {
    try {
      await _catalog.launch(app);
    } on Exception catch (e) {
      _tell(FilesNotice('Could not start ${app.label}: $e'));
    }
  }

  /// Puts [app] on the desktop, as a file that starts it.
  Future<void> pin(InstalledApp app) async {
    try {
      await desktop.store.newApp(DesktopFile.forAndroid(name: app.label, component: app.id));
      _tell(FilesNotice('${app.label} is on home'));
    } on Exception catch (e) {
      _tell(FilesNotice('Could not put ${app.label} on home: $e'));
    }
  }

  void _tell(FilesNotice notice) {
    if (!_notices.isClosed) _notices.add(notice);
  }

  @override
  void dispose() {
    desktop.removeListener(notifyListeners);
    desktop.dispose();
    _catalog.removeListener(_appsChanged);
    _catalog.dispose();
    _desktopNotices?.cancel();
    _home.cancel();
    _wallpaperChanges?.cancel();
    _klakuChanges?.cancel();
    _toDesktop.close();
    _notices.close();
    super.dispose();
  }
}

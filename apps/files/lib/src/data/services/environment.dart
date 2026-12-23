import 'package:klaku_app/klaku_app.dart';

import 'app_source.dart';
import 'ejector.dart';
import 'files_prefs.dart';
import 'folder_files.dart';
import 'opener.dart';
import 'places.dart';
import 'sample_home.dart';
import 'storage_access.dart';
import 'trash.dart';
import 'wallpaper.dart';

/// Everything Files depends on that differs by platform: the file system, the
/// trash, the places, the settings and the file opener; and on a phone, the
/// desktop folder as the home screen, the installed apps, and the access to
/// shared storage. Made from the platform in one place, `filesEnvironment` in
/// `native_environment.dart`; [FilesEnvironment.sample] is an in-memory home.
/// Adding a service here means every platform must provide it.
class FilesEnvironment {
  const FilesEnvironment({
    required this.home,
    required this.files,
    required this.trash,
    required this.places,
    required this.settings,
    required this.klaku,
    String? opensAt,
    this.layout = FilesLayout.window,
    this.access,
    this.folderRequests = const Stream.empty(),
    this.opener = const NoOpener(),
    this.ejector = const NoEjector(),
    this.desktop,
    this.apps = const NoApps(),
    this.homePresses = const Stream.empty(),
    this.wallpaper = const NoWallpaper(),
  }) : opensAt = opensAt ?? home;

  /// An in-memory home folder with some sample files, opened with [opener]:
  /// nothing opens, unless a shell hosting Files has an app for it. Files
  /// opens at its desktop. On [platform]'s file system, which must be in
  /// memory, or a fresh memory platform's. For the web demo and tests.
  static Future<FilesEnvironment> sample({Opener opener = const NoOpener(), KlakuPlatform? platform}) async {
    final klaku = platform ?? KlakuPlatform.memory('files');
    final fs = klaku.fs;
    const home = '/home/you';
    await writeSampleHome(fs, home);
    final trash = Trash(fs: fs, root: '$home/.local/share/Trash');
    return FilesEnvironment(
      home: home,
      files: FolderFiles(fs),
      trash: trash,
      places: XdgPlaces(fs: fs, home: home, trash: trash.files),
      settings: FilesPrefs.of(klaku),
      opener: opener,
      klaku: klaku.settings,
      opensAt: '$home/Desktop',
    );
  }

  /// Where Files' trails start.
  final String home;

  /// The folder Files opens at: the folder it was asked to open, or [home].
  final String opensAt;

  final FilesLayout layout;

  /// What Files must ask the system for before showing any files, or null
  /// where it needs nothing.
  final StorageAccess? access;

  /// Each folder Files is asked to open while it runs, which takes the place
  /// of the pages open.
  final Stream<String> folderRequests;

  final FolderFiles files;
  final Trash trash;
  final XdgPlaces places;

  /// Settings persisted between runs, keyed by [FilesPrefs].
  final Prefs settings;
  final Opener opener;

  /// Ejects removable devices.
  final Ejector ejector;

  /// The desktop folder, which Files shows as a phone's home screen. Null where
  /// Files isn't the home screen.
  final String? desktop;

  /// The installed apps, which home lists and can pin.
  final AppSource apps;

  /// Home button presses while Files is already the home screen.
  final Stream<void> homePresses;

  /// The wallpaper shown behind home.
  final Wallpaper wallpaper;

  /// Klaku's own settings, shared by every Klaku app: the platform's, keyed
  /// by [KlakuPrefs].
  final Prefs klaku;
}

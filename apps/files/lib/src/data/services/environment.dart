import 'package:file/memory.dart';
import 'package:klaku_app/klaku_app.dart';

import 'app_source.dart';
import 'ejector.dart';
import 'folder_files.dart';
import 'opener.dart';
import 'places.dart';
import 'settings_file.dart';
import 'sample_home.dart';
import 'trash.dart';
import 'wallpaper.dart';

/// Everything Files runs over that differs by platform: the folders, the
/// trash, the places, the settings and what opens a file; on a phone, the
/// desktop as home and the apps installed. Each platform makes its own in
/// one place: the desktop's in `native_environment.dart`, a home kept in
/// memory by [FilesEnvironment.sample]. A service added here is one every
/// platform has to say how it gives.
class FilesEnvironment {
  const FilesEnvironment({
    required this.home,
    required this.files,
    required this.trash,
    required this.places,
    required this.settings,
    this.opener = const NoOpener(),
    this.ejector = const NoEjector(),
    this.desktop,
    this.apps = const NoApps(),
    this.homePresses = const Stream.empty(),
    this.wallpaper = const NoWallpaper(),
    this.klaku,
  });

  /// A home in memory, with a few things in it, which nothing opens: the
  /// web demo and tests.
  static Future<FilesEnvironment> sample() async {
    final fs = MemoryFileSystem();
    const home = '/home/you';
    await writeSampleHome(fs, home);
    final trash = Trash(fs: fs, root: '$home/.local/share/Trash');
    return FilesEnvironment(
      home: home,
      files: FolderFiles(fs),
      trash: trash,
      places: XdgPlaces(fs: fs, home: home, trash: trash.files),
      settings: SettingsFile(fs.file('$home/.config/klaku/files/settings.json')),
    );
  }

  /// Where Files opens, and what its trail starts from.
  final String home;

  final FolderFiles files;
  final Trash trash;
  final XdgPlaces places;

  /// What Files keeps between runs.
  final SettingsFile settings;
  final Opener opener;

  /// What takes a device out.
  final Ejector ejector;

  /// The desktop folder, which Files shows as a phone's home screen; none
  /// where Files is not home.
  final String? desktop;

  /// The apps installed, which home lists and pins.
  final AppSource apps;

  /// Presses of the Home button while Files is home already.
  final Stream<void> homePresses;

  /// The picture behind home.
  final Wallpaper wallpaper;

  /// Klaku's own settings, which every Klaku app shares: the platform's
  /// where none is given.
  final SettingsSource? klaku;
}

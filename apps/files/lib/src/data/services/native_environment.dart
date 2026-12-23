import 'dart:io' show Platform;

import 'package:klaku_app/klaku_app.dart' show KlakuPlatform;

import 'android_apps.dart';
import 'android_opener.dart';
import 'android_storage.dart';
import 'android_wallpaper.dart';
import 'app_icons.dart';
import 'environment.dart';
import 'folder_files.dart';
import 'places.dart';
import 'settings_file.dart';
import 'trash.dart';
import 'udisks_ejector.dart';
import 'xdg_opener.dart';

/// The desktop environment over [platform]: the disk, starting at `$HOME`;
/// the trash in `$XDG_DATA_HOME/Trash`; app icons from the icon theme in
/// `$XDG_DATA_DIRS`; removable devices under `/run/media/$USER`; settings in
/// the platform's folder for Files; `xdg-open` to open files; and udisks to
/// eject.
FilesEnvironment desktopEnvironment(KlakuPlatform platform) {
  final fs = platform.fs;
  final env = Platform.environment;
  final home = env['HOME'] ?? '/';
  final dataHome = env['XDG_DATA_HOME'] ?? '$home/.local/share';
  final dataDirs = [
    dataHome,
    ...(env['XDG_DATA_DIRS'] ?? '/usr/local/share:/usr/share').split(':').where((d) => d.isNotEmpty),
  ];
  final trash = Trash(fs: fs, root: '$dataHome/Trash');
  return FilesEnvironment(
    home: home,
    files: FolderFiles(
      fs,
      iconOf: AppIcons(fs: fs, dataDirs: dataDirs).iconOf,
    ),
    trash: trash,
    places: XdgPlaces(
      fs: fs,
      home: home,
      trash: trash.files,
      media: env['USER'] == null ? null : '/run/media/${env['USER']}',
    ),
    settings: SettingsFile(platform.folders.config.childFile('settings.json')),
    opener: XdgOpener(fs),
    ejector: const UdisksEjector(),
    klaku: platform.settings,
  );
}

/// The Android environment over [platform]: shared storage as the home
/// folder, which [storage] has access to; a trash following the same spec in
/// a hidden `.Trash`; the phone's standard folders as places; settings in the
/// platform's folder for Files; files opened in the app Android chooses; and
/// `Documents/Desktop` as the home screen, with Android's installed apps.
FilesEnvironment androidEnvironment(KlakuPlatform platform, AndroidStorage storage) {
  final fs = platform.fs;
  final home = storage.sharedDir.path;
  final trash = Trash(fs: fs, root: '$home/.Trash');
  final apps = AndroidApps();
  return FilesEnvironment(
    home: home,
    files: FolderFiles(fs, androidAppOf: apps.known),
    trash: trash,
    places: XdgPlaces(fs: fs, home: home, trash: trash.files, folders: XdgPlaces.androidFolders),
    settings: SettingsFile(platform.folders.config.childFile('settings.json')),
    opener: AndroidOpener(fs: fs, files: storage, apps: apps),
    desktop: '$home/Documents/Desktop',
    apps: apps,
    homePresses: AndroidApps.homePresses(),
    wallpaper: AndroidWallpaper(),
    klaku: platform.settings,
  );
}

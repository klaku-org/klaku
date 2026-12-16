import 'dart:io' show Platform;

import 'package:file/local.dart';

import 'android_storage.dart';
import 'app_icons.dart';
import 'environment.dart';
import 'folder_files.dart';
import 'places.dart';
import 'settings_file.dart';
import 'udisks_ejector.dart';
import 'trash.dart';
import 'xdg_opener.dart';

/// The desktop's: the disk, from `$HOME`; the trash in
/// `$XDG_DATA_HOME/Trash`; apps' icons from the icon theme in
/// `$XDG_DATA_DIRS`; what is mounted in `/run/media/$USER`; settings in
/// `$XDG_CONFIG_HOME/klaku/files`; `xdg-open` to open things; and udisks to eject.
FilesEnvironment desktopEnvironment() {
  const fs = LocalFileSystem();
  final env = Platform.environment;
  final home = env['HOME'] ?? '/';
  final dataHome = env['XDG_DATA_HOME'] ?? '$home/.local/share';
  final dataDirs = [dataHome, ...(env['XDG_DATA_DIRS'] ?? '/usr/local/share:/usr/share').split(':').where((d) => d.isNotEmpty)];
  final trash = Trash(fs: fs, root: '$dataHome/Trash');
  return FilesEnvironment(
    home: home,
    files: FolderFiles(fs, iconOf: AppIcons(fs: fs, dataDirs: dataDirs).iconOf),
    trash: trash,
    places: XdgPlaces(fs: fs, home: home, trash: trash.files, media: env['USER'] == null ? null : '/run/media/${env['USER']}'),
    settings: SettingsFile(fs.file('${env['XDG_CONFIG_HOME'] ?? '$home/.config'}/klaku/files/settings.json')),
    opener: XdgOpener(fs),
    ejector: const UdisksEjector(),
  );
}

/// Android's: shared storage as the home, which [storage] has leave to use;
/// a trash kept by the same spec in its hidden `.Trash`; the phone's own
/// folders as the places; settings in the app's own folder; and files
/// opened in the app Android picks.
FilesEnvironment androidEnvironment(AndroidStorage storage) {
  const fs = LocalFileSystem();
  final home = storage.sharedDir.path;
  final trash = Trash(fs: fs, root: '$home/.Trash');
  return FilesEnvironment(
    home: home,
    files: FolderFiles(fs),
    trash: trash,
    places: XdgPlaces(fs: fs, home: home, trash: trash.files, folders: XdgPlaces.androidFolders),
    settings: SettingsFile(fs.file('${storage.appDir.path}/config/klaku/files/settings.json')),
    opener: storage,
  );
}

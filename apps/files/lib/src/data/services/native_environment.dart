import 'dart:io' show Platform;

import 'package:file/local.dart';

import 'app_icons.dart';
import 'environment.dart';
import 'folder_files.dart';
import 'places.dart';
import 'trash.dart';
import 'xdg_opener.dart';

/// The desktop's: the disk, from `$HOME`; the trash in
/// `$XDG_DATA_HOME/Trash`; apps' icons from the icon theme in
/// `$XDG_DATA_DIRS`; what is mounted in `/run/media/$USER`; and
/// `xdg-open` to open things.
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
    opener: XdgOpener(fs),
  );
}

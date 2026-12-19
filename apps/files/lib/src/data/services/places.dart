import 'package:file/file.dart';

import '../../domain/place.dart';

/// The places in the sidebar: the home's standard folders as named in XDG's
/// `user-dirs.dirs` (`~/Desktop`, `~/Documents`, …), the trash, and removable
/// devices mounted under [media].
class XdgPlaces {
  XdgPlaces({required this.fs, required this.home, required this.trash, this.media, this.folders = desktopFolders});

  final FileSystem fs;
  final String home;

  /// The trash's `files` folder, which is shown as a place like any other.
  final String trash;

  /// Where this user's removable devices are mounted, e.g. `/run/media/me`.
  final String? media;

  /// The home's standard folders, each as (its `user-dirs.dirs` key, its
  /// default folder if unset, its kind).
  final List<(String, String, PlaceKind)> folders;

  /// The desktop's standard folders, per XDG.
  static const desktopFolders = [
    ('XDG_DESKTOP_DIR', 'Desktop', PlaceKind.desktop),
    ('XDG_DOCUMENTS_DIR', 'Documents', PlaceKind.documents),
    ('XDG_PICTURES_DIR', 'Pictures', PlaceKind.pictures),
    ('XDG_MUSIC_DIR', 'Music', PlaceKind.music),
    ('XDG_VIDEOS_DIR', 'Videos', PlaceKind.videos),
    ('XDG_DOWNLOAD_DIR', 'Downloads', PlaceKind.downloads),
  ];

  /// A phone's standard folders, as Android names them in shared storage, with
  /// the desktop folder first, since Files uses it for the home screen.
  static const androidFolders = [
    ('', 'Documents/Desktop', PlaceKind.desktop),
    ('', 'Documents', PlaceKind.documents),
    ('', 'Pictures', PlaceKind.pictures),
    ('', 'DCIM', PlaceKind.pictures),
    ('', 'Music', PlaceKind.music),
    ('', 'Movies', PlaceKind.videos),
    ('', 'Download', PlaceKind.downloads),
  ];

  /// Every current place: the standard folders that exist, the trash, and each
  /// mounted device.
  Future<List<Place>> read() async {
    final named = await _userDirs();
    final places = <Place>[];
    for (final (key, fallback, kind) in folders) {
      final path = named[key] ?? fs.path.join(home, fallback);
      // A folder set to the home itself means there is none.
      if (fs.path.equals(path, home) || !await fs.isDirectory(path)) continue;
      places.add(Place(name: fs.path.basename(path), path: path, kind: kind));
    }
    places.add(Place(name: 'Trash', path: trash, kind: PlaceKind.trash));
    if (media case final media?) {
      try {
        await for (final device in fs.directory(media).list()) {
          if (device is Directory) {
            places.add(Place(name: device.basename, path: device.path, kind: PlaceKind.device, removable: true));
          }
        }
      } on FileSystemException {
        // Nothing mounted.
      }
    }
    return places;
  }

  /// Parses `~/.config/user-dirs.dirs`, which has one
  /// `XDG_DESKTOP_DIR="$HOME/Desktop"` line per folder.
  Future<Map<String, String>> _userDirs() async {
    final file = fs.file(fs.path.join(home, '.config', 'user-dirs.dirs'));
    final named = <String, String>{};
    try {
      for (final line in await file.readAsLines()) {
        final match = RegExp(r'^\s*(XDG_\w+_DIR)\s*=\s*"(.*)"\s*$').firstMatch(line);
        if (match == null) continue;
        named[match[1]!] = match[2]!.replaceFirst(RegExp(r'^\$HOME'), home);
      }
    } on FileSystemException {
      return named;
    }
    return named;
  }
}

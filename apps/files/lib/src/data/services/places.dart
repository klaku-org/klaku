import 'package:file/file.dart';

import '../../domain/place.dart';

/// The places down the side: a home's own folders, as XDG names them in
/// `user-dirs.dirs` (`~/Desktop`, `~/Documents`, …), the trash, and what is
/// mounted under [media]: a stick, a card.
class XdgPlaces {
  XdgPlaces({required this.fs, required this.home, required this.trash, this.media, this.folders = desktopFolders});

  final FileSystem fs;
  final String home;

  /// The trash's folder of files, which is a place like any other.
  final String trash;

  /// Where removable things are mounted for this person: `/run/media/me`.
  final String? media;

  /// A home's own folders, by the key `user-dirs.dirs` names each by and
  /// the folder it is where it names none.
  final List<(String, String, PlaceKind)> folders;

  /// The desktop's, as XDG has them.
  static const desktopFolders = [
    ('XDG_DESKTOP_DIR', 'Desktop', PlaceKind.desktop),
    ('XDG_DOCUMENTS_DIR', 'Documents', PlaceKind.documents),
    ('XDG_PICTURES_DIR', 'Pictures', PlaceKind.pictures),
    ('XDG_MUSIC_DIR', 'Music', PlaceKind.music),
    ('XDG_VIDEOS_DIR', 'Videos', PlaceKind.videos),
    ('XDG_DOWNLOAD_DIR', 'Downloads', PlaceKind.downloads),
  ];

  /// A phone's, as Android names them in shared storage, the desktop
  /// folder first, as Files makes it the home screen's.
  static const androidFolders = [
    ('', 'Documents/Desktop', PlaceKind.desktop),
    ('', 'Documents', PlaceKind.documents),
    ('', 'Pictures', PlaceKind.pictures),
    ('', 'DCIM', PlaceKind.pictures),
    ('', 'Music', PlaceKind.music),
    ('', 'Movies', PlaceKind.videos),
    ('', 'Download', PlaceKind.downloads),
  ];

  /// Every place there is now: the home's folders that are there, the
  /// trash, and each device mounted.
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

  /// `~/.config/user-dirs.dirs`: `XDG_DESKTOP_DIR="$HOME/Desktop"`, a line
  /// each.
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

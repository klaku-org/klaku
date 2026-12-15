import 'package:file/file.dart';
import 'package:flutter/painting.dart';

import 'file_image.dart';

/// An app's icon by its name, looked for as the freedesktop.org icon theme
/// spec looks: in `hicolor`'s pictures of each size, then `pixmaps`, in each
/// of [dataDirs]. Pictures only: an SVG is not drawn yet.
class AppIcons {
  AppIcons({required this.fs, required this.dataDirs});

  final FileSystem fs;

  /// `$XDG_DATA_HOME` and `$XDG_DATA_DIRS`, the nearest first.
  final List<String> dataDirs;

  final _found = <String, ImageProvider?>{};

  static const _sizes = ['128x128', '96x96', '64x64', '48x48', '256x256', '32x32'];

  ImageProvider? iconOf(String name) => _found.putIfAbsent(name, () => _look(name));

  ImageProvider? _look(String name) {
    if (name.startsWith('/')) return name.endsWith('.png') && fs.isFileSync(name) ? FsFileImage(fs.file(name)) : null;
    for (final dir in dataDirs) {
      for (final size in _sizes) {
        final path = fs.path.join(dir, 'icons', 'hicolor', size, 'apps', '$name.png');
        if (fs.isFileSync(path)) return FsFileImage(fs.file(path));
      }
      final pixmap = fs.path.join(dir, 'pixmaps', '$name.png');
      if (fs.isFileSync(pixmap)) return FsFileImage(fs.file(pixmap));
    }
    return null;
  }
}

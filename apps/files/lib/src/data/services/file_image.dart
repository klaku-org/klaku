import 'dart:ui' as ui;

import 'package:file/file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// A picture in a [File] on any [FileSystem], read when it is first drawn:
/// Flutter's `FileImage`, which takes `dart:io`'s file alone, for the disk
/// and a file system in memory both.
@immutable
class FsFileImage extends ImageProvider<FsFileImage> {
  const FsFileImage(this.file);

  final File file;

  @override
  Future<FsFileImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(FsFileImage key, ImageDecoderCallback decode) => MultiFrameImageStreamCompleter(
        codec: _load(decode),
        scale: 1,
        debugLabel: file.path,
        informationCollector: () => [ErrorDescription('Path: ${file.path}')],
      );

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      PaintingBinding.instance.imageCache.evict(this);
      throw StateError('${file.path} is empty and cannot be drawn.');
    }
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) => other is FsFileImage && other.file.path == file.path && other.file.fileSystem == file.fileSystem;

  @override
  int get hashCode => Object.hash(file.path, file.fileSystem);
}

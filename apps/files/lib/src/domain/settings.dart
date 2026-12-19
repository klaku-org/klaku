import 'package:flutter/foundation.dart';

/// What Files keeps between runs: the folders kept down the side, and
/// whether folders show as tiles or a list.
@immutable
class FilesSettings {
  const FilesSettings({this.kept = const [], this.tiles = false});

  /// Folders kept in the sidebar, by path, in the order they were kept.
  final List<String> kept;

  /// Whether folders show as tiles; a list where not.
  final bool tiles;

  FilesSettings copyWith({List<String>? kept, bool? tiles}) =>
      FilesSettings(kept: kept ?? this.kept, tiles: tiles ?? this.tiles);
}

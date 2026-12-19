import 'package:flutter/foundation.dart';

/// Settings persisted between runs: the folders added to the sidebar, and
/// whether folders show as tiles or a list.
@immutable
class FilesSettings {
  const FilesSettings({this.kept = const [], this.tiles = false});

  /// Folders added to the sidebar, by path, in the order they were added.
  final List<String> kept;

  /// Whether folders show as tiles. False means a list.
  final bool tiles;

  FilesSettings copyWith({List<String>? kept, bool? tiles}) =>
      FilesSettings(kept: kept ?? this.kept, tiles: tiles ?? this.tiles);
}

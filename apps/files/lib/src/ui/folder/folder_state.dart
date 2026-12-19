import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/entry.dart';
import '../../domain/place.dart';
import 'entries.dart';

/// An open folder as plain values: its name, the folders above it, its contents
/// and how they're shown. A view model provides one as its `state`; Widgetbook
/// stories build their own.
@immutable
class FolderState {
  const FolderState({
    required this.name,
    this.trail = const [],
    this.entries = const [],
    this.total,
    this.look = FolderLook.tiles,
    this.layoutOf,
    this.loading = false,
    this.query = '',
    this.sortBy = EntrySort.name,
    this.ascending = true,
    this.editing,
  });

  /// The folder's own name, shown as its title.
  final String name;

  /// The folders above it, outermost first.
  final List<Crumb> trail;

  /// The items to show: all of the folder's contents, or the search results.
  final List<Entry> entries;

  /// The folder's total item count, whether or not a search is active. Defaults
  /// to [entries]' length when null.
  final int? total;

  final FolderLook look;

  /// Tile positions on a board with the given column count, as arranged. When
  /// null, tiles are packed in order at their default sizes.
  final KTileLayout Function(int columns)? layoutOf;

  /// Whether the folder is still being read, with nothing to show yet.
  final bool loading;

  /// The current search text. Empty when not searching.
  final String query;

  /// The list's sort column, and [ascending] its direction. The view shows
  /// [entries] in the order given.
  final EntrySort sortBy;
  final bool ascending;

  /// The note open in its tile, edited where it sits, or null. Its tile is
  /// drawn large while it is, without being kept at that size.
  final String? editing;

  /// [editing] for a note with no file in the folder yet: one just started,
  /// or emptied. A name no file can have.
  static const unwritten = '/new note';

  /// The entry named [name], if there is one.
  Entry? entry(String name) => entries.where((e) => e.name == name).firstOrNull;

  /// Tile positions on a board [columns] wide, the note being [editing] drawn
  /// large. Search results are packed in order, since there's no arrangement
  /// to preserve.
  KTileLayout layout(int columns) {
    final layoutOf = this.layoutOf;
    final layout = layoutOf != null && query.isEmpty
        ? layoutOf(columns)
        : KTileLayout.packed(columns, [for (final entry in entries) (entry.name, sizeOf(entry))]);
    return switch (editing) {
      final editing? => layout.resized(editing, KTileSize.large),
      null => layout,
    };
  }

  /// The default tile size for [entry]: medium for pictures, notes, folders and
  /// documents, which preview their contents; small for apps.
  static KTileSize sizeOf(Entry entry) => switch (entry) {
    FolderEntry() || TextEntry() || PictureEntry() || DocumentEntry() => KTileSize.medium,
    AppEntry() => KTileSize.small,
  };
}

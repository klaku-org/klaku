import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/entry.dart';
import '../../domain/place.dart';
import 'entries.dart';

/// A folder open, as values: its name, the folders above it, what is in it
/// and how it is shown. A view model gives one as its `state`; a story
/// makes one.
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
  });

  /// The folder's own name, as its title.
  final String name;

  /// The folders above it, the farthest first.
  final List<Crumb> trail;

  /// What is shown of it: everything in it, or what the search finds.
  final List<Entry> entries;

  /// How many things are in it, searched or not; [entries]' count when
  /// null.
  final int? total;

  final FolderLook look;

  /// Where its tiles sit, on a board that many columns wide, as it was
  /// arranged; packed in order, each its kind's size, when null.
  final KTileLayout Function(int columns)? layoutOf;

  /// Still being read: nothing to show yet.
  final bool loading;

  /// What the search is narrowed to; empty when nothing is.
  final String query;

  /// What a list of it is in order of, and which way: a table's
  /// sorted column. The view shows [entries] in the order given.
  final EntrySort sortBy;
  final bool ascending;

  /// The entry called [name], where there is one.
  Entry? entry(String name) => entries.where((e) => e.name == name).firstOrNull;

  /// Where its tiles sit on a board [columns] wide. A search shows what it
  /// finds packed, as there is nothing of the arrangement to keep.
  KTileLayout layout(int columns) {
    final layoutOf = this.layoutOf;
    if (layoutOf != null && query.isEmpty) return layoutOf(columns);
    return KTileLayout.packed(columns, [for (final entry in entries) (entry.name, sizeOf(entry))]);
  }

  /// The size a tile of [entry] starts at: a picture, a note, a folder and a
  /// document show what is in them, an app is small.
  static KTileSize sizeOf(Entry entry) => switch (entry) {
        FolderEntry() || TextEntry() || PictureEntry() || DocumentEntry() => KTileSize.medium,
        AppEntry() => KTileSize.small,
      };
}

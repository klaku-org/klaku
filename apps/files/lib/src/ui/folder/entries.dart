import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/entry.dart';
import '../strings.dart';

export '../../domain/look.dart' show FolderLook;

/// Adds something to a folder: a folder or an app. [cell] is the empty
/// cell (column, row) long-pressed for it, or null when started from a button.
/// [anchor] is the widget that asked, for positioning a sheet when using a
/// mouse.
typedef AddHere = Future<void> Function(BuildContext anchor, (int, int)? cell);

/// A folder list's sort order: its table's columns.
enum EntrySort { name, kind, modified }

/// What kind of thing [entry] is, in [context]'s language: a document by its
/// extension, as `PDF`.
String kindOf(BuildContext context, Entry entry) {
  final strings = stringsOf(context);
  return switch (entry) {
    FolderEntry() => strings.kind('folder'),
    TextEntry() => strings.kind('text'),
    PictureEntry() => strings.kind('picture'),
    AppEntry() => strings.kind('app'),
    DocumentEntry(:final extension) when extension.isNotEmpty => extension,
    DocumentEntry() => strings.kind('file'),
  };
}

/// An entry's tile color: the one chosen for it, or its kind's default; for an
/// app, its icon's color as far as it's known yet.
KSwatchName swatchOf(Entry entry) =>
    entry.swatch ??
    switch (entry) {
      FolderEntry() => KSwatchName.sky,
      TextEntry() => KSwatchName.butter,
      AppEntry(:final colourImage, :final image) => switch (colourImage ?? image) {
        final picture? => KPictureSwatch.known(picture) ?? KSwatchName.stone,
        null => KSwatchName.stone,
      },
      PictureEntry() || DocumentEntry() => KSwatchName.stone,
    };

/// An entry as a tile, as a folder or the desktop shows it: a preview of its
/// contents rather than an icon for its kind.
Widget entryTile(
  Entry entry, {
  KTileSize size = KTileSize.medium,
  VoidCallback? onPressed,
  ValueChanged<Offset>? onContextMenu,
  bool? checked,
}) {
  final swatch = swatchOf(entry);
  // What an agent passes to a command that takes a file.
  final id = 'file:${entry.name}';
  return switch (entry) {
    FolderEntry(:final name, :final count, :final contents) => KFileTile.folder(
      name: name,
      count: count,
      contents: [for (final mark in contents.take(KFileTile.shownContents)) markIcon(mark)],
      swatch: swatch,
      size: size,
      checked: checked,
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      semanticIdentifier: id,
    ),
    TextEntry(:final name, :final excerpt) => KFileTile.text(
      name: name,
      excerpt: excerpt,
      swatch: swatch,
      size: size,
      checked: checked,
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      semanticIdentifier: id,
    ),
    PictureEntry(:final name, image: final image?) => KFileTile.picture(
      name: name,
      image: image,
      size: size,
      checked: checked,
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      semanticIdentifier: id,
    ),
    // A picture not yet drawn small is shown as a document of its type.
    PictureEntry() || DocumentEntry() => KFileTile.document(
      name: entry.stem,
      type: entry.extension.isEmpty ? '?' : entry.extension,
      detail: entry is DocumentEntry ? entry.detail : null,
      swatch: swatch,
      size: size,
      checked: checked,
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      semanticIdentifier: id,
    ),
    // Its icon's colour, once it is known, where none was chosen.
    AppEntry(:final label, :final icon, :final image, :final tinted, :final colourImage, :final count) => KAppTile(
      label: label,
      icon: icon,
      image: image,
      tintImage: tinted,
      colourImage: colourImage,
      count: count,
      swatch: entry.swatch,
      size: size,
      checked: checked,
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      semanticIdentifier: id,
    ),
  };
}

/// An entry's small icon, for a list row.
Widget entryIcon(Entry entry) => switch (entry) {
  AppEntry(:final icon, :final image, :final tinted, :final colourImage) => KAppIcon(
    swatch: entry.swatch,
    icon: icon,
    image: image,
    tintImage: tinted,
    colourImage: colourImage,
  ),
  PictureEntry(:final image?) => KFileIcon(image: image),
  FolderEntry() => KFileIcon(swatch: swatchOf(entry), icon: KIcons.folder),
  TextEntry() => KFileIcon(swatch: swatchOf(entry), icon: KIcons.letterText),
  PictureEntry() ||
  DocumentEntry() => entry.extension.isEmpty ? const KFileIcon(icon: KIcons.file) : KFileIcon(type: entry.extension),
};

/// The mark a folder's tile shows for one of its items.
KFileIcon markIcon(EntryMark mark) => switch (mark) {
  EntryMark.folder => const KFileIcon(swatch: KSwatchName.sky, icon: KIcons.folder),
  EntryMark.text => const KFileIcon(swatch: KSwatchName.butter, icon: KIcons.letterText),
  EntryMark.picture => const KFileIcon(swatch: KSwatchName.rose, icon: KIcons.image),
  EntryMark.document => const KFileIcon(icon: KIcons.fileText),
  EntryMark.app => const KFileIcon(swatch: KSwatchName.lilac, icon: KIcons.appWindow),
};

/// When [entry] was last modified, in relative words, e.g. `2 days ago`.
String? modifiedOf(BuildContext context, Entry entry) {
  final modified = entry.modified;
  if (modified == null) return null;
  return KLocalizations.of(context).ago(agoOf(modified, clock.now()));
}

/// The detail line under an entry's name in a list: its kind, plus its item
/// count or modification time.
String entryDetail(BuildContext context, Entry entry) {
  final more = switch (entry) {
    FolderEntry(count: final count?) => stringsOf(context).items(count),
    DocumentEntry(detail: final detail?) => detail,
    _ => modifiedOf(context, entry),
  };
  final kind = kindOf(context, entry);
  return more == null ? kind : '$kind · $more';
}

/// An entry as a list row: its icon, its name (truncated in the middle when
/// long), and its details.
KListRow entryRow(
  BuildContext context,
  Entry entry, {
  VoidCallback? onPressed,
  ValueChanged<Offset>? onContextMenu,
  bool? checked,
}) => KListRow(
  leading: entryIcon(entry),
  title: KMiddleText(entry is AppEntry ? entry.label : entry.name),
  subtitle: Text(entryDetail(context, entry)),
  checked: checked,
  onPressed: onPressed,
  onContextMenu: onContextMenu,
  semanticIdentifier: 'file:${entry.name}',
);

/// Items in the open folder being dragged, by name.
@immutable
class Dragged {
  const Dragged(this.names);

  final Set<String> names;

  /// What dragging [entry] picks up: everything selected if it's part of the
  /// selection, otherwise just it.
  static Dragged of(Entry entry, KSelection<String> selection) =>
      Dragged(selection.active && selection.contains(entry.name) ? selection.chosen : {entry.name});

  /// Whether these items can be dropped into [folder]: it must be a folder, and
  /// not one of the items being dragged.
  bool canGoInto(Entry folder) => folder is FolderEntry && !names.contains(folder.name);
}

/// Items dropped on a folder elsewhere (a trail step or a sidebar place),
/// identified by path.
typedef MoveTo = void Function(Set<String> names, String path);

/// Items dropped on a folder inside the open folder, identified by name.
typedef MoveInto = void Function(Set<String> names, String folder);

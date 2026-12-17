import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/entry.dart';

/// Something to be added to a folder: a note, a folder, an app. [cell] is the
/// empty one held for it, a column and a row; null from a button. [anchor]
/// is what asked, for a sheet to open by under a mouse.
typedef AddHere = Future<void> Function(BuildContext anchor, (int, int)? cell);

/// How a folder's things are shown: as tiles, where they sit, or as a list.
enum FolderLook { tiles, list }

/// What a list of a folder is in order of: its table's columns.
enum EntrySort { name, kind, modified }

/// How many things there are, in words: the meta by a folder's name.
String thingsCount(int count) => count == 1 ? '1 thing' : '$count things';

/// An entry's tile colour: the one chosen for it, or its kind's; an app's,
/// its icon's, as far as that is known yet.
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

/// An entry as a tile, as a folder or the desktop shows it: what is in it
/// rather than an icon for its kind.
Widget entryTile(
  Entry entry, {
  KTileSize size = KTileSize.medium,
  VoidCallback? onPressed,
  ValueChanged<Offset>? onContextMenu,
  bool? checked,
}) {
  final swatch = swatchOf(entry);
  final id = 'entry.${entry.name}';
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
    TextEntry(:final name, :final title, :final excerpt) => KFileTile.text(
        name: name,
        title: title,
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

/// An entry's small mark, for a row.
Widget entryIcon(Entry entry) => switch (entry) {
      AppEntry(:final icon, :final image, :final tinted, :final colourImage) => KAppIcon(swatch: entry.swatch, icon: icon, image: image, tintImage: tinted, colourImage: colourImage),
      PictureEntry(:final image?) => KFileIcon(image: image),
      FolderEntry() => KFileIcon(swatch: swatchOf(entry), icon: KIcons.folder),
      TextEntry() => KFileIcon(swatch: swatchOf(entry), icon: KIcons.stickyNote),
      PictureEntry() || DocumentEntry() => entry.extension.isEmpty ? const KFileIcon(icon: KIcons.file) : KFileIcon(type: entry.extension),
    };

/// A folder tile's mark for one of the things in it.
KFileIcon markIcon(EntryMark mark) => switch (mark) {
      EntryMark.folder => const KFileIcon(swatch: KSwatchName.sky, icon: KIcons.folder),
      EntryMark.text => const KFileIcon(swatch: KSwatchName.butter, icon: KIcons.stickyNote),
      EntryMark.picture => const KFileIcon(swatch: KSwatchName.rose, icon: KIcons.image),
      EntryMark.document => const KFileIcon(icon: KIcons.fileText),
      EntryMark.app => const KFileIcon(swatch: KSwatchName.lilac, icon: KIcons.appWindow),
    };

/// When [entry] last changed, as people say it: `2 days ago`.
String? modifiedOf(BuildContext context, Entry entry) {
  final modified = entry.modified;
  if (modified == null) return null;
  return KLocalizations.of(context).ago(agoOf(modified, clock.now()));
}

/// What a row says under an entry's name: its kind, and how much is in it
/// or when it changed.
String entryDetail(BuildContext context, Entry entry) {
  final more = switch (entry) {
    FolderEntry(count: final count?) => thingsCount(count),
    DocumentEntry(detail: final detail?) => detail,
    _ => modifiedOf(context, entry),
  };
  return more == null ? entry.kind : '${entry.kind} · $more';
}

/// An entry as a row of a list: its mark, its name cut in the middle where
/// it is long, and what it is.
KListRow entryRow(BuildContext context, Entry entry, {VoidCallback? onPressed, ValueChanged<Offset>? onContextMenu, bool? checked}) => KListRow(
      leading: entryIcon(entry),
      title: KMiddleText(entry is AppEntry ? entry.label : entry.name),
      subtitle: Text(entryDetail(context, entry)),
      checked: checked,
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      semanticIdentifier: 'entry.${entry.name}',
    );

/// What is picked up and dropped elsewhere: things in the folder open, by
/// name.
@immutable
class Dragged {
  const Dragged(this.names);

  final Set<String> names;

  /// What a drag of [entry] picks up: everything chosen where it is one of
  /// them, else it alone.
  static Dragged of(Entry entry, KSelection<String> selection) =>
      Dragged(selection.active && selection.contains(entry.name) ? selection.chosen : {entry.name});

  /// Whether it can go into [folder]: not a folder into itself.
  bool canGoInto(Entry folder) => folder is FolderEntry && !names.contains(folder.name);
}

/// Things dropped on a folder elsewhere, by its path: a step of the trail,
/// a place in the sidebar.
typedef MoveTo = void Function(Set<String> names, String path);

/// Things dropped on a folder in the folder open, by its name.
typedef MoveInto = void Function(Set<String> names, String folder);

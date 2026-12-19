import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/note.dart';
import '../core/confirm_delete.dart';
import '../core/notes_theme.dart';

/// Every note, open or not, newest first, drawn from [notes] alone.
///
/// This is the index, not a board: it answers which notes exist, since a note
/// whose window was closed has nowhere else to be found. Where a note sits is
/// its window's business.
///
/// An [AppScreen]: on a phone its title and More on the top line and search
/// and New at the foot; in a window, one bar over the notes.
class NotesListView extends StatefulWidget {
  const NotesListView({
    required this.notes,
    required this.onSearch,
    this.searching = false,
    required this.onNew,
    required this.onOpen,
    required this.onDelete,
    this.onShowSettings,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  /// The notes to list, oldest first: those with words, or those the
  /// search finds.
  final List<Note> notes;

  /// Whether [notes] are those a search found, not every note.
  final bool searching;

  /// What the notes are to be narrowed to, as it is typed; empty for all.
  final ValueChanged<String> onSearch;

  final VoidCallback onNew;
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onDelete;

  /// Brings up the settings; the menu offering it is left out without it.
  final VoidCallback? onShowSettings;

  /// What a frameless window needs from the list in place of a frame: a close
  /// button, a strip to drag it by, and edges to resize it from. Each is left
  /// out when null.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  State<NotesListView> createState() => _NotesListViewState();
}

class _NotesListViewState extends State<NotesListView> {
  final _menu = KMenuController();
  String? _menuFor;

  void _openMenu(String id, Offset at) {
    setState(() => _menuFor = id);
    _menu.openAt(at);
  }

  @override
  Widget build(BuildContext context) {
    Widget list = AppScreen(
      title: 'notes',
      search: AppSearch(placeholder: 'Search notes', onChanged: widget.onSearch),
      primary: KIconButton(
        icon: KIcons.plus,
        tooltip: 'New note',
        semanticIdentifier: 'new',
        primary: true,
        onPressed: widget.onNew,
      ),
      actions: [
        if (widget.onShowSettings case final showSettings?)
          KMenuAnchor(
            alignEnd: true,
            items: [
              KMenuItem(
                icon: KIcons.settings2,
                label: 'Settings',
                semanticIdentifier: 'settings',
                onPressed: showSettings,
              ),
            ],
            builder: (context, menu, _) => KIconButton(
              icon: KIcons.ellipsis,
              tooltip: 'More',
              semanticIdentifier: 'more',
              selected: menu.isOpen,
              onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            ),
          ),
      ],
      onClose: widget.onClose,
      onDragStart: widget.onBeginMove,
      body: _notes,
    );
    list = KNarrowest(child: list);
    if (widget.onBeginResize case final resize?) list = ResizeFrame(enabled: true, onResize: resize, child: list);
    return list;
  }

  /// The notes, newest first, under [heading] where the window has room
  /// for one.
  Widget _notes(BuildContext context, Widget? heading) {
    final theme = KlakuTheme.of(context);
    final gutter = KLayoutGrid.of(context).margin;
    final notes = widget.notes.reversed.toList();
    if (notes.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?heading,
          Expanded(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(gutter),
                child: Text(
                  !widget.searching ? 'No notes yet. Press + to start one.' : 'No notes match.',
                  textAlign: TextAlign.center,
                  style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted),
                ),
              ),
            ),
          ),
        ],
      );
    }
    final menuFor = _menuFor;
    return KMenuAnchor(
      controller: _menu,
      items: [
        if (menuFor != null) ...[
          KMenuItem(icon: KIcons.externalLink, label: 'Open note', onPressed: () => widget.onOpen(menuFor)),
          KMenuItem(
            icon: KIcons.trash2,
            label: 'Delete note',
            danger: true,
            onPressed: () async {
              if (await confirmDelete(context)) widget.onDelete(menuFor);
            },
          ),
        ],
      ],
      child: KList(
        lead: heading,
        itemCount: notes.length,
        itemBuilder: (context, i) => _noteRow(
          context,
          notes[i],
          onOpen: () => widget.onOpen(notes[i].id),
          onContextMenu: (at) => _openMenu(notes[i].id, at),
        ),
      ),
    );
  }
}

/// A note as a row of the list: its colour, as the note is; the date leads
/// the second line, so the words have the full width.
KListRow _noteRow(
  BuildContext context,
  Note note, {
  required VoidCallback onOpen,
  required ValueChanged<Offset> onContextMenu,
}) {
  final preview = previewOf(note.text);
  return KListRow(
    swatch: note.color.swatchName,
    title: Text(note.title),
    subtitle: KTimeAgo(note.modified, builder: (context, ago) => Text(preview.isEmpty ? ago : '$ago · $preview')),
    onPressed: onOpen,
    onContextMenu: onContextMenu,
  );
}

/// The first words after a note's title, its markdown marks taken out: what
/// a row has room for.
String previewOf(String text) {
  final lines = text.trim().split('\n').skip(1).map((line) => line.trim()).where((line) => line.isNotEmpty);
  return lines
      .map(
        (line) => line
            .replaceFirst(RegExp(r'^(#+|>|[-*+]( \[[ xX]\])?|\d+[.)])\s+'), '')
            .replaceAll(RegExp(r'\*\*|__|~~|`|(?<!\w)[*_](?!\s)|(?<!\s)[*_](?!\w)'), ''),
      )
      .join(' · ');
}

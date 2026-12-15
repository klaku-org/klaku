import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/note.dart';
import 'package:klaku_window/klaku_window.dart';
import '../core/confirm_delete.dart';
import '../core/notes_theme.dart';

/// Every note, open or not, newest first, drawn from [notes] alone.
///
/// This is the index, not a board: it answers which notes exist, since a note
/// whose window was closed has nowhere else to be found. Where a note sits is
/// its window's business.
///
/// Its title is the chrome, Metro's way, with its commands on the same line.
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
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  bool _searching = false;

  final _menu = KMenuController();
  String? _menuFor;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() {
      if (!_searchFocus.hasFocus && _search.text.trim().isEmpty) _closeSearch();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _toggleSearch() => _searching ? _closeSearch() : setState(() => _searching = true);

  void _closeSearch() {
    if (!_searching) return;
    _search.clear();
    widget.onSearch('');
    setState(() => _searching = false);
  }

  void _openMenu(String id, Offset at) {
    setState(() => _menuFor = id);
    _menu.openAt(at);
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final gutter = KLayoutGrid.of(context).margin;
    Widget list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WindowTitle(
          title: 'notes',
          meta: '${widget.notes.length}',
          // The list's commands are on the title's line, as a dialog's or a
          // page's header has them, with close last.
          actions: [
            KIconButton(icon: KIcons.plus, tooltip: 'New note', onPressed: widget.onNew),
            TextFieldTapRegion(
              // Part of the field, as far as taps go: pressing it while the
              // field has focus puts search away, rather than the press
              // taking the focus, closing an empty field, and the release
              // opening it again.
              child: KIconButton(icon: KIcons.search, tooltip: 'Search', selected: _searching, onPressed: _toggleSearch),
            ),
            if (widget.onShowSettings case final showSettings?)
              KMenuAnchor(
                alignEnd: true,
                items: [KMenuItem(icon: KIcons.settings2, label: 'Settings…', onPressed: showSettings)],
                builder: (context, menu, _) => KIconButton(
                  icon: KIcons.ellipsis,
                  tooltip: 'Menu',
                  selected: menu.isOpen,
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                ),
              ),
          ],
          onDragStart: widget.onBeginMove,
          onClose: widget.onClose,
        ),
        if (_searching)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: gutter),
            child: CallbackShortcuts(
              bindings: {const SingleActivator(LogicalKeyboardKey.escape): _closeSearch},
              child: KTextField(
                controller: _search,
                focusNode: _searchFocus,
                autofocus: true,
                placeholder: 'Search',
                leading: const Icon(KIcons.search),
                textInputAction: TextInputAction.search,
                onChanged: widget.onSearch,
              ),
            ),
          ),
        Expanded(
          child: Builder(
            builder: (context) {
              final notes = widget.notes.reversed.toList();
              if (notes.isEmpty) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.all(gutter),
                    child: Text(
                      !widget.searching ? 'No notes yet. Press + to start one.' : 'No notes match.',
                      textAlign: TextAlign.center,
                      style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted),
                    ),
                  ),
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
                  itemCount: notes.length,
                  itemBuilder: (context, i) =>
                      _noteRow(context, notes[i], onOpen: () => widget.onOpen(notes[i].id), onContextMenu: (at) => _openMenu(notes[i].id, at)),
                ),
              );
            },
          ),
        ),
      ],
    );
    list = KNarrowest(child: list);
    if (widget.onBeginResize case final resize?) list = ResizeFrame(enabled: true, onResize: resize, child: list);
    return list;
  }
}

/// A note as a row of the list: its colour, as the note is; the date leads
/// the second line, so the words have the full width.
KListRow _noteRow(BuildContext context, Note note, {required VoidCallback onOpen, required ValueChanged<Offset> onContextMenu}) {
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

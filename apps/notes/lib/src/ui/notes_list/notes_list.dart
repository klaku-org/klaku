import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/note.dart';
import '../../domain/note_edge.dart';
import '../core/at_least.dart';
import '../core/confirm_delete.dart';
import '../core/notes_theme.dart';
import '../core/resize_frame.dart';
import '../core/window_bar.dart';
import 'notes_list_view_model.dart';

/// Every note, open or not, newest first.
///
/// This is the index, not a board: it answers which notes exist, since a note
/// whose window was closed has nowhere else to be found. Where a note sits is
/// its window's business.
///
/// Its title is the chrome, Metro's way, with its commands on the same line.
class NotesList extends StatefulWidget {
  const NotesList({
    required this.viewModel,
    required this.onNew,
    required this.onOpen,
    required this.onDelete,
    this.onShowSettings,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  final NotesListViewModel viewModel;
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
  final ValueChanged<NoteEdge>? onBeginResize;

  @override
  State<NotesList> createState() => _NotesListState();
}

class _NotesListState extends State<NotesList> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  bool _searching = false;

  final _menu = KMenuController();
  String? _menuFor;

  NotesListViewModel get _viewModel => widget.viewModel;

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
    _viewModel.search('');
    setState(() => _searching = false);
  }

  void _openMenu(String id, Offset at) {
    setState(() => _menuFor = id);
    _menu.openAt(at);
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final gutter = theme.density.gutter;
    Widget list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) => WindowTitle(
            title: 'notes',
            meta: '${_viewModel.notes.length}',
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
        ),
        if (_searching)
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, 0, gutter, KSpace.s12),
            child: CallbackShortcuts(
              bindings: {const SingleActivator(LogicalKeyboardKey.escape): _closeSearch},
              child: KTextField(
                controller: _search,
                focusNode: _searchFocus,
                autofocus: true,
                placeholder: 'Search',
                leading: const Icon(KIcons.search),
                textInputAction: TextInputAction.search,
                onChanged: _viewModel.search,
              ),
            ),
          ),
        // Across the window: it ends the header, as a dialog's rule does.
        const KDivider(),
        Expanded(
          // The canvas, so the room below the last note reads as the ground the
          // notes lie on, not as a page left blank.
          child: ColoredBox(
            color: theme.colors.canvas,
            child: ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) {
                final notes = _viewModel.notes.reversed.toList();
                if (notes.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(gutter),
                      child: Text(
                        !_viewModel.isSearching ? 'No notes yet. Press + to start one.' : 'No notes match.',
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
                  child: ListView.builder(
                    itemCount: notes.length,
                    itemBuilder: (context, i) => _NoteRow(
                      note: notes[i],
                      onOpen: () => widget.onOpen(notes[i].id),
                      onContextMenu: (at) => _openMenu(notes[i].id, at),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // A band of the window's own colour closes it at the foot, as the
        // header does at the top, so the canvas is framed.
        const KDivider(),
        const SizedBox(height: KSpace.s16),
      ],
    );
    list = AtLeastWide(width: 240, child: list);
    if (widget.onBeginResize case final resize?) list = ResizeFrame(enabled: true, onResize: resize, child: list);
    return list;
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.note, required this.onOpen, required this.onContextMenu});

  final Note note;
  final VoidCallback onOpen;
  final ValueChanged<Offset> onContextMenu;

  @override
  Widget build(BuildContext context) {
    final preview = previewOf(note.text);
    final modified = formatModified(note.modified, DateTime.now());
    // Each row is its note's colour, as the note is; the date leads the
    // second line, so the words have the full width.
    return KListRow(
      swatch: note.color.swatchIn(context),
      title: Text(note.title),
      subtitle: Text(preview.isEmpty ? modified : '$modified · $preview'),
      onPressed: onOpen,
      onContextMenu: onContextMenu,
    );
  }
}

/// The first words after a note's title, its markdown marks taken out: what
/// a row has room for.
String previewOf(String text) {
  final lines = text.trim().split('\n').skip(1).map((line) => line.trim()).where((line) => line.isNotEmpty);
  return lines
      .map((line) => line
          .replaceFirst(RegExp(r'^(#+|>|[-*+]( \[[ xX]\])?|\d+[.)])\s+'), '')
          .replaceAll(RegExp(r'\*\*|__|~~|`|(?<!\w)[*_](?!\s)|(?<!\s)[*_](?!\w)'), ''))
      .join(' · ');
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// A time today, a date this year, and a full date otherwise.
String formatModified(DateTime modified, DateTime now) {
  final local = modified.toLocal();
  if (local.year == now.year && local.month == now.month && local.day == now.day) {
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
  final date = '${local.day} ${_months[local.month - 1]}';
  return local.year == now.year ? date : '$date ${local.year}';
}

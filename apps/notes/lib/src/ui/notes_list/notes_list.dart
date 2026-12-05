import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/note.dart';
import '../../domain/note_color.dart';
import '../../domain/note_edge.dart';
import '../core/confirm_delete.dart';
import '../core/markdown_spans.dart';
import '../core/resize_frame.dart';
import '../core/window_bar.dart';
import 'notes_list_view_model.dart';

/// Every note, open or not, newest last.
///
/// This is the index, not a board: it answers which notes exist, since a note
/// whose window was closed has nowhere else to be found. Where a note sits is
/// its window's business.
class NotesList extends StatelessWidget {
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

  static const _paper = NoteColor.gray;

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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget list = Scaffold(
      backgroundColor: _paper.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The list is a grey note: the same bar as every note, in grey,
          // with the same commands in the same places, and search.
          WindowBar(
            color: _paper,
            onDragStart: onBeginMove,
            children: [
              _Search(viewModel: viewModel, onNew: onNew, ink: _paper.ink),
              if (onShowSettings case final showSettings?)
                MenuAnchor(
                  menuChildren: [
                    MenuItemButton(
                      leadingIcon: const Icon(Icons.settings_outlined),
                      onPressed: showSettings,
                      child: const Text('Settings…'),
                    ),
                  ],
                  builder: (context, menu, _) => BarButton(
                    icon: Icons.more_horiz,
                    tooltip: 'Menu',
                    ink: _paper.ink,
                    onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                  ),
                ),
              if (onClose case final close?) BarButton(icon: Icons.close, tooltip: 'Close', ink: _paper.ink, onPressed: close),
            ],
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) {
                final notes = viewModel.notes;
                if (notes.isEmpty) {
                  return Center(
                    child: Text(
                      !viewModel.isSearching ? 'No notes yet. Press + to start one.' : 'No notes match.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
                    ),
                  );
                }
                return _Deck(notes: notes, onOpen: onOpen, onDelete: onDelete);
              },
            ),
          ),
        ],
      ),
    );
    if (onBeginResize case final resize?) list = ResizeFrame(enabled: true, onResize: resize, child: list);
    return list;
  }
}

/// New and search, on the left of the list's bar. Search is a button until
/// pressed; then it opens into a field across the bar, until it is put away
/// with back or Escape, or left empty.
class _Search extends StatefulWidget {
  const _Search({required this.viewModel, required this.onNew, required this.ink});

  final NotesListViewModel viewModel;
  final VoidCallback onNew;
  final Color ink;

  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _text.text.trim().isEmpty) _close();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _close() {
    _text.clear();
    widget.viewModel.search('');
    setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.ink;
    // Keyed, so the back button is never the new-note button rebuilt: an
    // empty field shuts when the press on back takes its focus, before the
    // release, which would otherwise land on new.
    if (!_open) {
      return Expanded(
        child: Row(
          key: const ValueKey('closed'),
          children: [
            BarButton(icon: Icons.add, tooltip: 'New note', ink: ink, onPressed: widget.onNew),
            const Spacer(),
            BarButton(icon: Icons.search, tooltip: 'Search', ink: ink, onPressed: () => setState(() => _open = true)),
          ],
        ),
      );
    }
    return Expanded(
      child: Row(
        key: const ValueKey('open'),
        children: [
          BarButton(icon: Icons.arrow_back, tooltip: 'Done searching', ink: ink, onPressed: _close),
          Expanded(
            child: CallbackShortcuts(
              bindings: {const SingleActivator(LogicalKeyboardKey.escape): _close},
              child: SizedBox(
                height: 26,
                child: TextField(
                  controller: _text,
                  focusNode: _focus,
                  autofocus: true,
                  style: TextStyle(color: ink, fontSize: 13.5),
                  cursorColor: ink,
                  decoration: InputDecoration(
                    hintText: 'Search…',
                    hintStyle: TextStyle(color: ink.withValues(alpha: 0.45)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.7),
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(6)),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: widget.viewModel.search,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// The notes as a deck: each card lies over the one before it, so of every
/// card but the last only its band and title show. The last has nothing on
/// it and shows whole.
class _Deck extends StatefulWidget {
  const _Deck({required this.notes, required this.onOpen, required this.onDelete});

  final List<Note> notes;
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onDelete;

  @override
  State<_Deck> createState() => _DeckState();
}

class _DeckState extends State<_Deck> {
  static const _padding = EdgeInsets.fromLTRB(16, 12, 16, 16);

  final _menu = MenuController();
  final _scroll = ScrollController();
  String? _menuFor;

  @override
  void initState() {
    super.initState();
    // The newest note is at the bottom, so the deck opens there.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// The card whose showing strip holds [y], in the deck's own coordinates.
  /// The last card has no card on it, so everything below is the last card.
  String? _noteAt(double y, double stride) {
    final notes = widget.notes;
    if (notes.isEmpty || y < 0) return null;
    return notes[(y ~/ stride).clamp(0, notes.length - 1)].id;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        controller: _scroll,
        padding: _padding,
        // A window is mapped at a sliver before it gets its size.
        child: _deck(context, max(0, constraints.maxWidth - _padding.horizontal)),
      ),
    );
  }

  Widget _deck(BuildContext context, double width) {
    final notes = widget.notes;
    final scaler = MediaQuery.textScalerOf(context);
    final style = DefaultTextStyle.of(context).style;
    const stride = _NoteCard.stride;
    // Every card is a square as wide as the deck.
    final height = notes.isEmpty ? 0.0 : (notes.length - 1) * stride + width;

    final menuFor = _menuFor;
    return MenuAnchor(
      controller: _menu,
      menuChildren: [
        if (menuFor != null) ...[
          MenuItemButton(
            leadingIcon: const Icon(Icons.open_in_new),
            onPressed: () => widget.onOpen(menuFor),
            child: const Text('Open note'),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.delete_outline),
            onPressed: () async {
              if (await confirmDelete(context)) widget.onDelete(menuFor);
            },
            child: const Text('Delete note'),
          ),
        ],
      ],
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            if (_noteAt(details.localPosition.dy, stride) case final id?) widget.onOpen(id);
          },
          onSecondaryTapUp: (details) {
            final id = _noteAt(details.localPosition.dy, stride);
            if (id == null) return;
            setState(() => _menuFor = id);
            _menu.open(position: details.localPosition);
          },
          child: SizedBox(
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Later cards are drawn over earlier ones, as a deck lies.
                for (final (i, note) in notes.indexed)
                  Positioned(
                    key: ValueKey(note.id),
                    top: i * stride,
                    left: 0,
                    right: 0,
                    height: width,
                    child: IgnorePointer(
                      child: _NoteCard(
                        note: note,
                        // Covered, a card shows only its title.
                        bodyLines: i == notes.length - 1 ? _NoteCard.linesIn(width, style, scaler) : 0,
                        onOpen: () => widget.onOpen(note.id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note, required this.bodyLines, required this.onOpen});

  final Note note;

  /// How many lines of its body the card shows, none when covered.
  final int bodyLines;

  /// For assistive technology only; the deck takes pointer input itself.
  final VoidCallback onOpen;

  static const _band = 4.0;
  static const _header = 36.0;

  static const _bodyStyle = TextStyle(fontSize: 13.5, height: 1.35);
  static const _inset = 12.0;

  /// How far each card lies below the one before it: far enough to show its
  /// band and its title.
  static const stride = _band + _header;

  /// How many lines of body fit under the title of a card [side] square.
  static int linesIn(double side, TextStyle style, TextScaler scaler) =>
      max(1, ((side - _band - _header - _inset) / _lineHeight(style, scaler)).floor());

  static double _lineHeight(TextStyle style, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: ' ', style: style.merge(_bodyStyle)),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    try {
      return painter.preferredLineHeight;
    } finally {
      painter.dispose();
    }
  }

  static const _shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)));

  @override
  Widget build(BuildContext context) {
    final ink = note.color.ink;
    final title = note.title;
    final rest = _body(note.text);
    return Semantics(
      button: true,
      label: title,
      onTap: onOpen,
      child: DecoratedBox(
        // Cast upward onto the card beneath, which is what tells one card
        // from the next where they overlap.
        decoration: const ShapeDecoration(
          shape: _shape,
          shadows: [BoxShadow(color: Color(0x1F000000), blurRadius: 6, offset: Offset(0, -1))],
        ),
        child: Material(
          color: note.color.paper,
          shape: _shape,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: _band, color: note.color.band),
              SizedBox(
                height: _header,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatModified(note.modified, DateTime.now()),
                        style: TextStyle(color: ink.withValues(alpha: 0.6), fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
              if (rest.isNotEmpty && bodyLines > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(_inset, 0, _inset, _inset),
                  child: Text.rich(
                    markdownSpans(rest, style: _bodyStyle.copyWith(color: ink.withValues(alpha: 0.85))),
                    maxLines: bodyLines,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What follows a note's first line, which titles its card.
String _body(String text) {
  final trimmed = text.trim();
  final newline = trimmed.indexOf('\n');
  return newline < 0 ? '' : trimmed.substring(newline + 1).trim();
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

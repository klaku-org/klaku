import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../domain/note.dart';
import '../core/confirm_delete.dart';
import '../core/markdown_spans.dart';
import 'notes_folder_dialog.dart';
import 'notes_list_view_model.dart';

/// Every note, open or not, newest first.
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
    this.notesFolder,
    this.onChangeFolder,
    super.key,
  });

  final NotesListViewModel viewModel;
  final VoidCallback onNew;
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onDelete;

  /// Where the notes are, and how to move them elsewhere; the menu offering
  /// it is left out without both.
  final Directory? notesFolder;
  final Future<void> Function(Directory dir)? onChangeFolder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF3F2F1),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Row(
              children: [
                Expanded(child: Text('Klaku Notes', style: theme.textTheme.titleLarge)),
                IconButton(icon: const Icon(Icons.add), tooltip: 'New note', onPressed: onNew),
                if ((notesFolder, onChangeFolder) case (final folder?, final onChange?))
                  MenuAnchor(
                    menuChildren: [
                      MenuItemButton(
                        leadingIcon: const Icon(Icons.folder_outlined),
                        onPressed: () => showNotesFolderDialog(context, current: folder, onChange: onChange),
                        child: const Text('Notes folder…'),
                      ),
                    ],
                    builder: (context, menu, _) => IconButton(
                      icon: const Icon(Icons.more_vert),
                      tooltip: 'Menu',
                      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search…',
                prefixIcon: Icon(Icons.search),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderSide: BorderSide.none),
              ),
              onChanged: viewModel.search,
            ),
          ),
          const SizedBox(height: 8),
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
  }
}

/// The notes as a deck: each card overlaps the one before it, so only its
/// band and first line show. Pointing at a card raises it to full height and
/// the cards below make room; moving down the deck riffles through it.
///
/// Which card the pointer is on is read from the deck at rest, where every
/// card owns one title's height, not from where the cards happen to be drawn.
/// So nothing a pointer is aiming at runs away from it: the raised card's
/// title stays where it was, and one title's height further down is always
/// the next card, which slides up to meet the pointer.
class _Deck extends StatefulWidget {
  const _Deck({required this.notes, required this.onOpen, required this.onDelete});

  final List<Note> notes;
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onDelete;

  @override
  State<_Deck> createState() => _DeckState();
}

class _DeckState extends State<_Deck> with SingleTickerProviderStateMixin {
  static const _padding = EdgeInsets.fromLTRB(16, 4, 16, 16);
  static const _gap = 8.0;

  /// How far each card is raised, 0 to 1, by note id, with its velocity.
  final Map<String, ({double value, double velocity})> _raised = {};
  late final Ticker _ticker = createTicker(_step);
  Duration _last = Duration.zero;
  String? _pointed;

  /// Where the pointer is on screen, to find its card again after a scroll
  /// moves the deck under a pointer that did not move.
  Offset? _pointer;
  final _content = GlobalKey();

  final _menu = MenuController();
  String? _menuFor;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// The card whose resting strip holds [y], in the deck's own coordinates.
  /// The last card has no card on it, so everything below is the last card.
  String? _noteAt(double y) {
    final notes = widget.notes;
    if (notes.isEmpty || y < 0) return null;
    return notes[(y ~/ _NoteCard.collapsed).clamp(0, notes.length - 1)].id;
  }

  void _hover(Offset global, Offset local) {
    _pointer = global;
    _point(_noteAt(local.dy));
  }

  void _repoint() {
    final pointer = _pointer;
    final box = _content.currentContext?.findRenderObject() as RenderBox?;
    if (pointer == null || box == null || !box.hasSize) return;
    _point(_noteAt(box.globalToLocal(pointer).dy));
  }

  void _point(String? id) {
    if (_pointed == id) return;
    _pointed = id;
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  /// A spring per card, a touch under critical damping so a raised card
  /// settles with the faintest overshoot.
  void _step(Duration elapsed) {
    final dt = (_last == Duration.zero ? 1 / 60 : (elapsed - _last).inMicroseconds / 1e6).clamp(0, 1 / 30);
    _last = elapsed;
    const stiffness = 320.0, damping = 30.0;
    var moving = false;
    setState(() {
      for (final note in widget.notes) {
        final target = note.id == _pointed ? 1.0 : 0.0;
        var (:value, :velocity) = _raised[note.id] ?? (value: 0.0, velocity: 0.0);
        velocity += (stiffness * (target - value) - damping * velocity) * dt;
        value += velocity * dt;
        if ((target - value).abs() < 0.001 && velocity.abs() < 0.01) {
          (value, velocity) = (target, 0);
        } else {
          moving = true;
        }
        _raised[note.id] = (value: value, velocity: velocity);
      }
    });
    if (!moving) _ticker.stop();
  }

  void _openMenu(Offset local) {
    final id = _noteAt(local.dy);
    if (id == null) return;
    setState(() => _menuFor = id);
    _menu.open(position: local);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => NotificationListener<ScrollUpdateNotification>(
        onNotification: (_) {
          _repoint();
          return false;
        },
        child: SingleChildScrollView(
          padding: _padding,
          // A window is mapped at a sliver before it gets its size.
          child: _deck(context, max(0, constraints.maxWidth - _padding.horizontal)),
        ),
      ),
    );
  }

  Widget _deck(BuildContext context, double width) {
    final notes = widget.notes;
    final scaler = MediaQuery.textScalerOf(context);
    final style = DefaultTextStyle.of(context).style;
    // Every card is a square as wide as the deck; a raised one opens only as
    // far as its words go.
    final sizes = [for (final note in notes) _NoteCard.measure(note, width, style, scaler)];
    final tops = <double>[];
    var y = 0.0;
    for (final (i, note) in notes.indexed) {
      tops.add(y);
      final raised = _raised[note.id]?.value ?? 0;
      // A raised card makes room for itself and leaves a little air under it.
      y += _NoteCard.collapsed + raised * (sizes[i].reveal - _NoteCard.collapsed + _gap);
    }
    // Nothing lies on the last card, so all of it shows.
    if (notes.isNotEmpty) y = tops.last + width;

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
        onEnter: (event) => _hover(event.position, event.localPosition),
        onHover: (event) => _hover(event.position, event.localPosition),
        onExit: (_) {
          _pointer = null;
          _point(null);
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            if (_noteAt(details.localPosition.dy) case final id?) widget.onOpen(id);
          },
          onSecondaryTapUp: (details) => _openMenu(details.localPosition),
          child: SizedBox(
            key: _content,
            height: y,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Later cards are drawn over earlier ones, as a deck lies.
                // Drawn only: where they are drawn is not where they are hit.
                for (final (i, note) in notes.indexed)
                  Positioned(
                    key: ValueKey(note.id),
                    top: tops[i],
                    left: 0,
                    right: 0,
                    height: width,
                    child: IgnorePointer(
                      child: _NoteCard(note: note, bodyLines: sizes[i].lines, onOpen: () => widget.onOpen(note.id)),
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

  /// How many lines of the note fit under its title in a square card.
  final int bodyLines;

  /// For assistive technology only; the deck takes pointer input itself.
  final VoidCallback onOpen;

  static const _band = 4.0;
  static const _header = 36.0;

  /// What shows of a card lying under the next: its band and first line.
  static const collapsed = _band + _header;

  static const _bodyStyle = TextStyle(fontSize: 13.5, height: 1.35);
  static const _inset = 12.0;

  /// A card [side] wide, which is also how tall it is drawn: as many lines
  /// as fit under the title in that square, and how much of the square its
  /// text takes, which is how far a raised card pushes the deck below it.
  /// [style] is the text style the card inherits, measured as it is drawn.
  static ({int lines, double reveal}) measure(Note note, double side, TextStyle style, TextScaler scaler) {
    final rest = _body(note.text);
    final spans = markdownSpans(rest.isEmpty ? ' ' : rest, style: style.merge(_bodyStyle));
    final painter = TextPainter(
      text: spans,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..setPlaceholderDimensions(markerDimensions(spans));
    try {
      painter.layout(maxWidth: max(0, side - 2 * _inset));
      final lines = max(1, ((side - collapsed - _inset) / painter.preferredLineHeight).floor());
      if (rest.isEmpty) return (lines: lines, reveal: collapsed + _inset / 2);
      painter
        ..maxLines = lines
        ..layout(maxWidth: max(0, side - 2 * _inset));
      // Cut short, a card opens to its whole square, so it reads as one.
      if (painter.didExceedMaxLines) return (lines: lines, reveal: side);
      return (lines: lines, reveal: min(side, collapsed + painter.height + _inset));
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
              if (rest.isNotEmpty)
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

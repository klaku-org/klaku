import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';

import 'note_host.dart';
import 'palette.dart';

/// One note, filling its window.
///
/// The paper is the whole window. Its commands sit on a band across the top
/// that is also what the window is dragged by, and they show only while the
/// note is being handled — hovered or focused — keeping their space when they
/// fade, so the writing never moves. At 320px, commands that never went away
/// would be a fifth of the note.
class NotePage extends StatefulWidget {
  const NotePage({
    required this.store,
    required this.id,
    required this.host,
    required this.onDelete,
    this.onNew,
    this.onClose,
    this.onShowList,
    this.autofocus = false,
    super.key,
  });

  final NoteBook store;
  final String id;
  final NoteHost host;
  final bool autofocus;
  final VoidCallback onDelete;

  /// Commands a host may not have; each is left out of the note when null.
  final VoidCallback? onNew;
  final VoidCallback? onClose;
  final VoidCallback? onShowList;

  @override
  State<NotePage> createState() => _NotePageState();
}

class _NotePageState extends State<NotePage> {
  late final TextEditingController _text;
  bool _hovered = false;
  bool _menuOpen = false;
  String _title = '';

  @override
  void initState() {
    super.initState();
    final note = widget.store[widget.id]!;
    _text = TextEditingController(text: note.text)..addListener(_onEdited);
    _title = note.title;
  }

  void _onEdited() {
    widget.store.setText(widget.id, _text.text);
    final title = widget.store[widget.id]?.title;
    if (title != null && title != _title) {
      _title = title;
      widget.host.setTitle(title);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    final note = widget.store[widget.id];
    // Nothing to lose, so nothing to ask.
    if (note == null || note.isEmpty) return widget.onDelete();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this note?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed ?? false) widget.onDelete();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.host]),
      builder: (context, _) {
        final note = widget.store[widget.id];
        if (note == null) return const SizedBox.shrink();
        final color = note.color;
        final handled = _hovered || _menuOpen || widget.host.isActive;
        return MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Material(
            color: color.paper,
            child: _ResizeFrame(
              enabled: widget.host.canDrag,
              onResize: (edge) => widget.host.beginResize(context, edge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Band(
                    color: color,
                    visible: handled,
                    onDragStart: widget.host.canDrag ? () => widget.host.beginMove(context) : null,
                    children: [
                      if (widget.onNew case final onNew?)
                        _BandButton(icon: Icons.add, tooltip: 'New note', ink: color.ink, onPressed: onNew),
                      const Spacer(),
                      MenuAnchor(
                        onOpen: () => setState(() => _menuOpen = true),
                        onClose: () => setState(() => _menuOpen = false),
                        menuChildren: [
                          _ColorRow(
                            selected: color,
                            onSelected: (c) => widget.store.setColor(widget.id, c),
                          ),
                          const Divider(height: 1),
                          if (widget.onShowList case final onShowList?)
                            MenuItemButton(
                              leadingIcon: const Icon(Icons.list),
                              onPressed: onShowList,
                              child: const Text('Notes list'),
                            ),
                          MenuItemButton(
                            leadingIcon: const Icon(Icons.delete_outline),
                            onPressed: _confirmDelete,
                            child: const Text('Delete note'),
                          ),
                        ],
                        builder: (context, menu, _) => _BandButton(
                          icon: Icons.more_horiz,
                          tooltip: 'Menu',
                          ink: color.ink,
                          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                        ),
                      ),
                      if (widget.onClose case final onClose?)
                        _BandButton(icon: Icons.close, tooltip: 'Close', ink: color.ink, onPressed: onClose),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: TextField(
                        controller: _text,
                        autofocus: widget.autofocus,
                        maxLines: null,
                        expands: true,
                        cursorColor: color.ink,
                        style: TextStyle(color: color.ink, fontSize: 15, height: 1.4),
                        decoration: InputDecoration.collapsed(
                          hintText: 'Take a note…',
                          hintStyle: TextStyle(color: color.ink.withValues(alpha: 0.45)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The strip across the top: commands, and the handle the window moves by.
class _Band extends StatelessWidget {
  const _Band({required this.color, required this.visible, required this.children, this.onDragStart});

  final NoteColor color;
  final bool visible;
  final List<Widget> children;
  final VoidCallback? onDragStart;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 150),
        // Faded commands stay where a screen reader can find them; hover is
        // not something a screen reader can do.
        alwaysIncludeSemantics: true,
        child: IgnorePointer(
          ignoring: !visible,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Behind the buttons, so a press on one is the button's alone.
              // A raw Listener, not a drag gesture: the compositor takes the
              // pointer as soon as it goes down, and a recognizer waiting to
              // see whether this is a drag would miss its moment.
              Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) {
                  if (event.buttons == kPrimaryButton) onDragStart?.call();
                },
                child: ColoredBox(color: color.band),
              ),
              Row(children: children),
            ],
          ),
        ),
      ),
    );
  }
}

class _BandButton extends StatelessWidget {
  const _BandButton({required this.icon, required this.tooltip, required this.ink, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final Color ink;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        icon: Icon(icon, size: 18),
        color: ink,
        tooltip: tooltip,
        onPressed: onPressed,
      );
}

class _ColorRow extends StatelessWidget {
  const _ColorRow({required this.selected, required this.onSelected});

  final NoteColor selected;
  final ValueChanged<NoteColor> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final color in NoteColor.values)
            Padding(
              padding: const EdgeInsets.all(3),
              child: Semantics(
                button: true,
                selected: color == selected,
                label: color.name,
                child: InkWell(
                  onTap: () => onSelected(color),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: color.band,
                      border: Border.all(
                        color: color == selected ? const Color(0xFF201F1E) : const Color(0x33000000),
                        width: color == selected ? 2 : 1,
                      ),
                    ),
                    child: color == selected ? Icon(Icons.check, size: 16, color: color.ink) : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Thin margins along every edge and corner that start a resize, standing in
/// for the frame the window does not have.
class _ResizeFrame extends StatelessWidget {
  const _ResizeFrame({required this.enabled, required this.onResize, required this.child});

  final bool enabled;
  final ValueChanged<NoteEdge> onResize;
  final Widget child;

  static const _edge = 5.0;
  static const _corner = 14.0;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    Widget grip(NoteEdge edge, MouseCursor cursor) => Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (event.buttons == kPrimaryButton) onResize(edge);
          },
          child: MouseRegion(cursor: cursor),
        );
    return Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(left: _corner, right: _corner, top: 0, height: _edge,
            child: grip(NoteEdge.north, SystemMouseCursors.resizeUp)),
        Positioned(left: _corner, right: _corner, bottom: 0, height: _edge,
            child: grip(NoteEdge.south, SystemMouseCursors.resizeDown)),
        Positioned(top: _corner, bottom: _corner, left: 0, width: _edge,
            child: grip(NoteEdge.west, SystemMouseCursors.resizeLeft)),
        Positioned(top: _corner, bottom: _corner, right: 0, width: _edge,
            child: grip(NoteEdge.east, SystemMouseCursors.resizeRight)),
        Positioned(left: 0, top: 0, width: _corner, height: _edge,
            child: grip(NoteEdge.northWest, SystemMouseCursors.resizeUpLeft)),
        Positioned(right: 0, top: 0, width: _corner, height: _edge,
            child: grip(NoteEdge.northEast, SystemMouseCursors.resizeUpRight)),
        Positioned(left: 0, bottom: 0, width: _corner, height: _corner,
            child: grip(NoteEdge.southWest, SystemMouseCursors.resizeDownLeft)),
        Positioned(right: 0, bottom: 0, width: _corner, height: _corner,
            child: grip(NoteEdge.southEast, SystemMouseCursors.resizeDownRight)),
      ],
    );
  }
}

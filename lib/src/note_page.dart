// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/_window.dart';

import 'gtk.dart';
import 'note_store.dart';
import 'palette.dart';
import 'window_platform.dart';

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
    required this.window,
    required this.platform,
    required this.onNew,
    required this.onClose,
    required this.onDelete,
    required this.onShowList,
    this.autofocus = false,
    super.key,
  });

  final NoteStore store;
  final String id;
  final RegularWindowController window;
  final WindowPlatform platform;
  final bool autofocus;
  final VoidCallback onNew;
  final VoidCallback onClose;
  final VoidCallback onDelete;
  final VoidCallback onShowList;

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
      widget.window.setTitle(title);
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
      listenable: Listenable.merge([widget.store, widget.window]),
      builder: (context, _) {
        final note = widget.store[widget.id];
        if (note == null) return const SizedBox.shrink();
        final color = note.color;
        final handled = _hovered || _menuOpen || widget.window.isActivated;
        return MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Material(
            color: color.paper,
            child: _ResizeFrame(
              enabled: widget.platform.frameless,
              onResize: (edge) => widget.platform.beginResize(widget.window, edge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Band(
                    color: color,
                    visible: handled,
                    onDragStart: widget.platform.frameless ? () => widget.platform.beginMove(widget.window) : null,
                    children: [
                      _BandButton(icon: Icons.add, tooltip: 'New note', ink: color.ink, onPressed: widget.onNew),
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
                          MenuItemButton(
                            leadingIcon: const Icon(Icons.list),
                            onPressed: widget.onShowList,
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
                      _BandButton(icon: Icons.close, tooltip: 'Close', ink: color.ink, onPressed: widget.onClose),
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
  final ValueChanged<WindowEdge> onResize;
  final Widget child;

  static const _edge = 5.0;
  static const _corner = 14.0;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    Widget grip(WindowEdge edge, MouseCursor cursor) => Listener(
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
            child: grip(WindowEdge.north, SystemMouseCursors.resizeUp)),
        Positioned(left: _corner, right: _corner, bottom: 0, height: _edge,
            child: grip(WindowEdge.south, SystemMouseCursors.resizeDown)),
        Positioned(top: _corner, bottom: _corner, left: 0, width: _edge,
            child: grip(WindowEdge.west, SystemMouseCursors.resizeLeft)),
        Positioned(top: _corner, bottom: _corner, right: 0, width: _edge,
            child: grip(WindowEdge.east, SystemMouseCursors.resizeRight)),
        Positioned(left: 0, top: 0, width: _corner, height: _edge,
            child: grip(WindowEdge.northWest, SystemMouseCursors.resizeUpLeft)),
        Positioned(right: 0, top: 0, width: _corner, height: _edge,
            child: grip(WindowEdge.northEast, SystemMouseCursors.resizeUpRight)),
        Positioned(left: 0, bottom: 0, width: _corner, height: _corner,
            child: grip(WindowEdge.southWest, SystemMouseCursors.resizeDownLeft)),
        Positioned(right: 0, bottom: 0, width: _corner, height: _corner,
            child: grip(WindowEdge.southEast, SystemMouseCursors.resizeDownRight)),
      ],
    );
  }
}

import 'dart:math';

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/note_color.dart';
import '../../domain/note_edge.dart';
import '../core/confirm_delete.dart';
import 'markdown_controller.dart';
import 'markdown_editing.dart';
import 'note_view_model.dart';

/// One note, filling its window.
///
/// The paper is the whole window. Its commands sit on a band across the top
/// that is also what the window is dragged by, and they show only while the
/// note is being handled — hovered or focused — keeping their space when they
/// fade, so the writing never moves. At 320px, commands that never went away
/// would be a fifth of the note.
class NotePage extends StatefulWidget {
  const NotePage({
    required this.viewModel,
    required this.onDelete,
    this.onNew,
    this.onClose,
    this.onShowList,
    super.key,
  });

  final NoteViewModel viewModel;
  final VoidCallback onDelete;

  /// Commands a host may not have; each is left out of the note when null.
  final VoidCallback? onNew;
  final VoidCallback? onClose;
  final VoidCallback? onShowList;

  @override
  State<NotePage> createState() => _NotePageState();
}

class _NotePageState extends State<NotePage> {
  late final MarkdownController _text;
  // Redrawing on focus shows the markers being edited, and hides them after.
  late final _focus = FocusNode()..addListener(() => setState(() {}));
  bool _hovered = false;
  bool _menuOpen = false;

  NoteViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _text = MarkdownController(focusNode: _focus, text: _viewModel.note?.text)..addListener(() => _viewModel.setText(_text.text));
    _viewModel.addListener(_takeOutsideEdit);
  }

  /// The note changed other than by typing here: edited in another program.
  /// The caret stays where it was, as far as the new text reaches.
  void _takeOutsideEdit() {
    final text = _viewModel.note?.text;
    if (text == null || text == _text.text) return;
    final selection = _text.selection;
    _text.value = TextEditingValue(
      text: text,
      selection: selection.isValid
          ? TextSelection(
              baseOffset: min(selection.baseOffset, text.length),
              extentOffset: min(selection.extentOffset, text.length),
            )
          : TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  void dispose() {
    _viewModel.removeListener(_takeOutsideEdit);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    // Nothing to lose, so nothing to ask.
    if (_viewModel.deleteNeedsConfirmation && !await confirmDelete(context)) return;
    widget.onDelete();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final note = _viewModel.note;
        if (note == null) return const SizedBox.shrink();
        final color = note.color;
        final handled = _hovered || _menuOpen || _viewModel.isActive;
        return MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Material(
            color: color.paper,
            child: _ResizeFrame(
              enabled: _viewModel.host.canDrag,
              onResize: (edge) => _viewModel.host.beginResize(context, edge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Band(
                    color: color,
                    visible: handled,
                    onDragStart: _viewModel.host.canDrag ? () => _viewModel.host.beginMove(context) : null,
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
                            onSelected: _viewModel.setColor,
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
                            onPressed: _delete,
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
                      child: CallbackShortcuts(
                        bindings: {
                          for (final (key, marker) in [(LogicalKeyboardKey.keyB, '**'), (LogicalKeyboardKey.keyI, '*')])
                            for (final activator in [SingleActivator(key, control: true), SingleActivator(key, meta: true)])
                              activator: () => _text.value = toggleWrap(_text.value, marker),
                        },
                        child: TextField(
                          controller: _text,
                          focusNode: _focus,
                          inputFormatters: [ContinueListsFormatter()],
                          autofocus: _viewModel.autofocus,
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

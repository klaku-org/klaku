import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/color_row.dart';
import '../core/confirm_delete.dart';
import '../core/resize_frame.dart';
import '../core/window_bar.dart';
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
    this.onShowSettings,
    super.key,
  });

  final NoteViewModel viewModel;
  final VoidCallback onDelete;

  /// Commands a host may not have; each is left out of the note when null.
  final VoidCallback? onNew;
  final VoidCallback? onClose;
  final VoidCallback? onShowList;
  final VoidCallback? onShowSettings;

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
            child: ResizeFrame(
              enabled: _viewModel.host.canDrag,
              onResize: (edge) => _viewModel.host.beginResize(context, edge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WindowBar(
                    color: color,
                    visible: handled,
                    onDragStart: _viewModel.host.canDrag ? () => _viewModel.host.beginMove(context) : null,
                    children: [
                      if (widget.onNew case final onNew?)
                        BarButton(icon: Icons.add, tooltip: 'New note', ink: color.ink, onPressed: onNew),
                      const Spacer(),
                      MenuAnchor(
                        onOpen: () => setState(() => _menuOpen = true),
                        onClose: () => setState(() => _menuOpen = false),
                        menuChildren: [
                          ColorRow(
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
                          if (widget.onShowSettings case final onShowSettings?)
                            MenuItemButton(
                              leadingIcon: const Icon(Icons.settings_outlined),
                              onPressed: onShowSettings,
                              child: const Text('Settings…'),
                            ),
                          MenuItemButton(
                            leadingIcon: const Icon(Icons.delete_outline),
                            onPressed: _delete,
                            child: const Text('Delete note'),
                          ),
                        ],
                        builder: (context, menu, _) => BarButton(
                          icon: Icons.more_horiz,
                          tooltip: 'Menu',
                          ink: color.ink,
                          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                        ),
                      ),
                      if (widget.onClose case final onClose?)
                        BarButton(icon: Icons.close, tooltip: 'Close', ink: color.ink, onPressed: onClose),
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

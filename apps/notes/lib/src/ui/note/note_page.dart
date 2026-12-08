import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../core/confirm_delete.dart';
import '../core/notes_theme.dart';
import '../core/resize_frame.dart';
import '../core/window_bar.dart';
import 'markdown_controller.dart';
import 'markdown_editing.dart';
import 'note_view_model.dart';

/// One note, filling its window.
///
/// The paper is the whole window, its first line the note's title, set large
/// and light. Its commands sit on a bar across the top, ruled off below,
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

  static final _titleStyle = KTypography.standard.title;

  @override
  void initState() {
    super.initState();
    _text = MarkdownController(focusNode: _focus, titleStyle: _titleStyle, text: _viewModel.note?.text)..addListener(() => _viewModel.setText(_text.text));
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
        final swatch = color.swatchIn(context);
        final ink = swatch.ink;
        final handled = _hovered || _menuOpen || _viewModel.isActive;
        return MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: ColoredBox(
            color: swatch.paper,
            child: ResizeFrame(
              enabled: _viewModel.host.canDrag,
              onResize: (edge) => _viewModel.host.beginResize(context, edge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WindowBar(
                    rule: swatch.rule,
                    visible: handled,
                    onDragStart: _viewModel.host.canDrag ? () => _viewModel.host.beginMove(context) : null,
                    children: [
                      if (widget.onNew case final onNew?)
                        KIconButton(icon: KIcons.plus, tooltip: 'New note', color: ink, onPressed: onNew),
                      const Spacer(),
                      KMenuAnchor(
                        alignEnd: true,
                        onOpen: () => setState(() => _menuOpen = true),
                        onClose: () => setState(() => _menuOpen = false),
                        items: [
                          KMenuSection(child: NoteColorPicker(selected: color, onSelected: _viewModel.setColor)),
                          const KMenuDivider(),
                          if (widget.onShowList case final onShowList?)
                            KMenuItem(icon: KIcons.list, label: 'Notes list', onPressed: onShowList),
                          if (widget.onShowSettings case final onShowSettings?)
                            KMenuItem(icon: KIcons.settings2, label: 'Settings…', onPressed: onShowSettings),
                          KMenuItem(icon: KIcons.trash2, label: 'Delete note', danger: true, onPressed: _delete),
                        ],
                        builder: (context, menu, _) => KIconButton(
                          icon: KIcons.ellipsis,
                          tooltip: 'Menu',
                          color: ink,
                          selected: menu.isOpen,
                          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                        ),
                      ),
                      if (widget.onClose case final onClose?)
                        KIconButton(icon: KIcons.x, tooltip: 'Close', color: ink, onPressed: onClose),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      // On the gutter, as the bar's icons are and the list's words.
                      padding: EdgeInsets.fromLTRB(
                        KlakuTheme.of(context).density.gutter,
                        KSpace.s12,
                        KlakuTheme.of(context).density.gutter,
                        KSpace.s16,
                      ),
                      child: CallbackShortcuts(
                        bindings: {
                          for (final (key, marker) in [(LogicalKeyboardKey.keyB, '**'), (LogicalKeyboardKey.keyI, '*')])
                            for (final activator in [SingleActivator(key, control: true), SingleActivator(key, meta: true)])
                              activator: () => _text.value = toggleWrap(_text.value, marker),
                        },
                        child: KTextField(
                          variant: KTextFieldVariant.bare,
                          controller: _text,
                          focusNode: _focus,
                          inputFormatters: [ContinueListsFormatter()],
                          autofocus: _viewModel.autofocus,
                          maxLines: null,
                          expands: true,
                          cursorColor: ink,
                          style: TextStyle(color: ink),
                          placeholder: 'Take a note…',
                          placeholderStyle: TextStyle(color: swatch.inkMuted),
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

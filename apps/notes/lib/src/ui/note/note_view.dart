import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/note.dart';
import '../../domain/note_color.dart';
import '../core/confirm_delete.dart';
import '../core/notes_theme.dart';
import 'markdown_controller.dart';
import 'markdown_editing.dart';

/// One note, filling its window, drawn from [note] alone.
///
/// The paper is the whole window, its first line the note's title, set large
/// and light. Its commands sit on a bar across the top, ruled off below,
/// that is also what the window is dragged by, and they show only while the
/// note is being handled — hovered or focused — keeping their space when they
/// fade, so the writing never moves. At 320px, commands that never went away
/// would be a fifth of the note.
///
/// The text is typed here and handed out by [onTextChanged]; a [note] whose
/// text is not what was typed was edited elsewhere, and is taken in.
class NoteView extends StatefulWidget {
  const NoteView({
    required this.note,
    required this.onTextChanged,
    required this.onColorChanged,
    required this.onDelete,
    this.active = false,
    this.autofocus = false,
    this.onNew,
    this.onClose,
    this.onShowList,
    this.onShowSettings,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  final Note note;

  /// Whether its commands show without the pointer over it: its window has
  /// the focus, or it is a page of its own.
  final bool active;

  /// Whether the note opens ready to type in: a note just made for writing.
  final bool autofocus;

  final ValueChanged<String> onTextChanged;
  final ValueChanged<NoteColor> onColorChanged;

  /// Deletes the note, asked first if it has words to lose.
  final VoidCallback onDelete;

  /// Commands a host may not have; each is left out of the note when null.
  final VoidCallback? onNew;
  final VoidCallback? onClose;
  final VoidCallback? onShowList;
  final VoidCallback? onShowSettings;

  /// What a frameless window needs from the note in place of a frame: its
  /// bar to drag it by, and edges to resize it from. Each is left out when
  /// null.
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  State<NoteView> createState() => _NoteViewState();
}

class _NoteViewState extends State<NoteView> {
  late final MarkdownController _text;
  // Redrawing on focus shows the markers being edited, and hides them after.
  late final _focus = FocusNode()..addListener(() => setState(() {}));
  bool _hovered = false;
  bool _menuOpen = false;

  static final _titleStyle = KTypography.standard.title;

  @override
  void initState() {
    super.initState();
    _text = MarkdownController(focusNode: _focus, titleStyle: _titleStyle, text: widget.note.text)
      ..addListener(() => widget.onTextChanged(_text.text));
  }

  @override
  void didUpdateWidget(NoteView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _takeOutsideEdit();
  }

  /// The note changed other than by typing here: edited in another program.
  /// The caret stays where it was, as far as the new text reaches.
  void _takeOutsideEdit() {
    final text = widget.note.text;
    if (text == _text.text) return;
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
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    // Nothing to lose, so nothing to ask.
    if (!widget.note.isEmpty && !await confirmDelete(context)) return;
    widget.onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.note.color;
    final swatch = color.swatchIn(context);
    final handled = _hovered || _menuOpen || widget.active;
    final touch = KlakuTheme.of(context).density != KDensity.compact;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      // On its swatch: everything in the note, its buttons and its text, is
      // drawn in the note's own colours.
      child: KTone.swatch(
        color.swatchName,
        child: ResizeFrame(
          enabled: widget.onBeginResize != null,
          onResize: widget.onBeginResize ?? (_) {},
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WindowBar(
                visible: handled,
                onDragStart: widget.onBeginMove,
                children: [
                  // Under a finger a note is a page, left by back where the thumb
                  // finds it; in a window it is closed, last.
                  if (touch && widget.onClose != null)
                    KIconButton(
                      icon: KIcons.chevronLeft,
                      tooltip: 'Back',
                      semanticIdentifier: 'back',
                      onPressed: widget.onClose,
                    ),
                  if (widget.onNew case final onNew?)
                    KIconButton(icon: KIcons.plus, tooltip: 'New note', onPressed: onNew),
                  const Spacer(),
                  KMenuAnchor(
                    alignEnd: true,
                    onOpen: () => setState(() => _menuOpen = true),
                    onClose: () => setState(() => _menuOpen = false),
                    items: [
                      KMenuSection(
                        child: NoteColorPicker(selected: color, onSelected: widget.onColorChanged),
                      ),
                      const KMenuDivider(),
                      if (widget.onShowList case final onShowList?)
                        KMenuItem(icon: KIcons.list, label: 'Notes list', onPressed: onShowList),
                      if (widget.onShowSettings case final onShowSettings?)
                        KMenuItem(icon: KIcons.settings2, label: 'Settings', onPressed: onShowSettings),
                      KMenuItem(icon: KIcons.trash2, label: 'Delete note', danger: true, onPressed: _delete),
                    ],
                    builder: (context, menu, _) => KIconButton(
                      icon: KIcons.ellipsis,
                      tooltip: 'More',
                      selected: menu.isOpen,
                      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                    ),
                  ),
                  if (!touch && widget.onClose != null)
                    KIconButton(icon: KIcons.x, tooltip: 'Close', onPressed: widget.onClose),
                ],
              ),
              Expanded(
                child: Padding(
                  // On the gutter, as the bar's icons are and the list's words.
                  padding: EdgeInsets.fromLTRB(
                    KLayoutGrid.of(context).margin,
                    KSpace.s12,
                    KLayoutGrid.of(context).margin,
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
                      autofocus: widget.autofocus,
                      maxLines: null,
                      expands: true,
                      cursorColor: swatch.ink,
                      placeholder: 'Take a note…',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

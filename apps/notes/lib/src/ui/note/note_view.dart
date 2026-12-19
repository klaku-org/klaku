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

/// One note filling its window, drawn from [note] alone.
///
/// The paper fills the whole window, and its first line, the note's title, is
/// set large and light. Its commands sit in a bar across the top, separated by
/// a divider, which also serves as the window's drag handle. They're visible
/// only while the note is hovered or focused, and keep their space when hidden,
/// so the text never moves. At 320px wide, always-visible commands would take a
/// fifth of the note.
///
/// Text is typed here and reported through [onTextChanged]. A [note] whose text
/// differs from what was typed was edited elsewhere, and is loaded.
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

  /// Whether the commands show without hovering: the window has focus, or it's
  /// a full-screen page.
  final bool active;

  /// Whether the note opens ready for typing, e.g. a newly created note.
  final bool autofocus;

  final ValueChanged<String> onTextChanged;
  final ValueChanged<NoteColor> onColorChanged;

  /// Deletes the note, asking first if it has text.
  final VoidCallback onDelete;

  /// Commands a host may not support; each is omitted when null.
  final VoidCallback? onNew;
  final VoidCallback? onClose;
  final VoidCallback? onShowList;
  final VoidCallback? onShowSettings;

  /// What a frameless window needs from the note instead of a frame: its bar to
  /// drag it by, and edges to resize it from. Each is omitted when null.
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
    // Asked for once drawn, not left to the field's autofocus, which gives way
    // to whatever already has focus, as the app around a note in a tile does.
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(NoteView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _takeOutsideEdit();
  }

  /// Loads a change made outside this view, e.g. in another program, keeping
  /// the caret where it was, within the new text's length.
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

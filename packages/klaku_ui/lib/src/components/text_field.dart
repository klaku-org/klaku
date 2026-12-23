import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../emoji/emoji.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';
import '../tokens/scheme.dart';
import 'emoji_picker.dart';
import 'feedback.dart';
import 'text_selection.dart';

/// How a [KTextField] is drawn.
///
/// {@category Buttons and inputs}
enum KTextFieldVariant {
  /// A field among other controls: a sunken well, raised and outlined in the
  /// focus color while editing; bordered at high contrast.
  boxed,

  /// Text only, for a field that is the page itself: an editor, a title.
  bare,
}

/// A text field built on Flutter's [EditableText], with platform-standard
/// mouse, touch and keyboard selection, a cut/copy/paste menu, and selection
/// handles for touch.
///
/// [placeholder] shows while it's empty. [errorText] shows under a
/// [KTextFieldVariant.boxed] field and gives it a danger-colored border.
/// [leading] and [trailing] sit inside a boxed field's border, e.g. a search
/// icon.
///
/// Ctrl+. (or Ctrl+;), the shortcut Linux desktops use in their own fields,
/// opens an emoji picker at the caret: a [KEmojiPicker] that keeps focus in the
/// field and types the chosen emoji over the selection. Escape, or a press
/// elsewhere, closes it.
///
/// {@category Buttons and inputs}
class KTextField extends StatefulWidget {
  const KTextField({
    this.controller,
    this.focusNode,
    this.variant = KTextFieldVariant.boxed,
    this.placeholder,
    this.errorText,
    this.leading,
    this.trailing,
    this.style,
    this.placeholderStyle,
    this.cursorColor,
    this.textAlign = TextAlign.start,
    this.autofocus = false,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.maxLines = 1,
    this.minLines,
    this.expands = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.onEditingComplete,
    this.onTapOutside,
    this.semanticLabel,
    this.semanticIdentifier,
    this.scrollPadding = const EdgeInsets.all(20),
    this.contextMenu = true,
    super.key,
  });

  /// Created if not given.
  final TextEditingController? controller;
  final FocusNode? focusNode;

  final KTextFieldVariant variant;
  final String? placeholder;
  final String? errorText;
  final Widget? leading;
  final Widget? trailing;

  /// Merged over the default: the label style in a boxed field, body text in a
  /// bare one, in the ink color.
  final TextStyle? style;

  /// Merged over the default: [style] in the muted ink.
  final TextStyle? placeholderStyle;

  final Color? cursorColor;
  final TextAlign textAlign;
  final bool autofocus;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;

  /// The maximum number of lines. Null for as many lines as the text has.
  final int? maxLines;
  final int? minLines;

  /// Whether to fill the available height. [maxLines] and [minLines] must be
  /// null.
  final bool expands;

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onEditingComplete;
  final TapRegionCallback? onTapOutside;

  /// The screen reader label, when no adjacent text labels the field.
  final String? semanticLabel;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  final EdgeInsets scrollPadding;

  /// Whether right-click or long-press shows the cut/copy/paste menu.
  final bool contextMenu;

  @override
  State<KTextField> createState() => _KTextFieldState();
}

class _KTextFieldState extends State<KTextField> implements TextSelectionGestureDetectorBuilderDelegate {
  TextEditingController? _ownController;
  FocusNode? _ownFocusNode;
  late final _selectionGestures = TextSelectionGestureDetectorBuilder(delegate: this);
  bool _showHandles = false;
  bool _hovered = false;

  TextEditingController get _controller => widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focusNode => widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  final GlobalKey<EditableTextState> editableTextKey = GlobalKey<EditableTextState>();

  @override
  bool get forcePressEnabled => false;

  @override
  bool get selectionEnabled => true;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_redraw);
  }

  @override
  void didUpdateWidget(KTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldFocus = oldWidget.focusNode ?? _ownFocusNode;
    if (oldFocus != _focusNode) {
      oldFocus?.removeListener(_redraw);
      _focusNode.addListener(_redraw);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_redraw);
    _ownController?.dispose();
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _redraw() {
    // The emoji go with the field: focus elsewhere, and they are put away.
    if (!_focusNode.hasFocus && _emojiPanel.isShowing) _emojiPanel.hide();
    setState(() {});
  }

  /// The emoji picker, opened at the caret with Ctrl+. or Ctrl+;.
  final _emojiPanel = OverlayPortalController(debugLabel: 'KTextField emoji');

  bool get _canTypeEmoji => widget.enabled && !widget.readOnly && !widget.obscureText;

  void _toggleEmoji() {
    if (_emojiPanel.isShowing) return _closeEmoji();
    setState(_emojiPanel.show);
  }

  void _closeEmoji() {
    if (_emojiPanel.isShowing) setState(_emojiPanel.hide);
  }

  /// Types [emoji] at the caret, replacing the selection. The picker closes and
  /// the field keeps focus.
  void _typeEmoji(KEmoji emoji, KEmoji? of) {
    KEmojiMemory.instance.chose(emoji, of: of);
    final value = _controller.value;
    final at = value.selection.isValid ? value.selection : TextSelection.collapsed(offset: value.text.length);
    _controller.value = value.replaced(at, emoji.text);
    widget.onChanged?.call(_controller.text);
    _closeEmoji();
    _focusNode.requestFocus();
  }

  /// The rectangle the emoji picker is positioned against, in [overlay]'s
  /// coordinates: horizontally at the caret, and vertically its line in a
  /// multi-line field or the whole field in a single-line one, so it doesn't
  /// overlap the border. The whole field if its text hasn't been laid out.
  Rect _caretIn(RenderBox overlay) {
    final box = context.findRenderObject()! as RenderBox;
    final field = MatrixUtils.transformRect(box.getTransformTo(overlay), Offset.zero & box.size);
    final editable = editableTextKey.currentState?.renderEditable;
    if (editable == null || !editable.attached) return field;
    final selection = _controller.selection;
    final local = editable.getLocalRectForCaret(
      TextPosition(offset: selection.isValid ? selection.extentOffset : _controller.text.length),
    );
    final caret = MatrixUtils.transformRect(editable.getTransformTo(overlay), local);
    return widget.maxLines == 1 ? Rect.fromLTRB(caret.left, field.top, caret.right, field.bottom) : caret;
  }

  Widget _emojiOverlay(BuildContext context) {
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    return Positioned.fill(
      child: CustomSingleChildLayout(
        delegate: _UnderCaret(_caretIn(overlay)),
        // Pressed in, it is part of the field, which keeps the focus.
        child: TextFieldTapRegion(
          onTapOutside: (_) => _closeEmoji(),
          child: KTone.raised(fill: false, child: Builder(builder: _emojiPanelOf)),
        ),
      ),
    );
  }

  Widget _emojiPanelOf(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    return Container(
      width: _emojiPanelSize.width,
      height: _emojiPanelSize.height,
      decoration: BoxDecoration(
        color: colors.background,
        border: Border.all(color: colors.rule),
        borderRadius: const BorderRadius.all(KRadius.overlay),
        boxShadow: theme.shadows.overlay,
      ),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: KLocalizations.of(context).emoji,
        child: FutureBuilder(
          future: KEmoji.drawable(),
          initialData: KEmoji.drawableNow,
          builder: (context, groups) => switch (groups.data) {
            final groups? => ListenableBuilder(
              listenable: KEmojiMemory.instance,
              builder: (context, _) => KEmojiPicker(
                groups: groups,
                recent: KEmojiMemory.instance.recent,
                shown: KEmojiMemory.instance.shown,
                onEmoji: _typeEmoji,
              ),
            ),
            null => Center(child: KProgress(label: KLocalizations.of(context).loading)),
          },
        ),
      ),
    );
  }

  /// The emoji picker's size: eight emoji across and five rows below the group
  /// bar, inside a hairline border.
  static const _emojiPanelSize = Size(
    8 * KEmojiPicker.cell + 2,
    KEmojiPicker.barHeight + KEmojiPicker.headerHeight + 5 * KEmojiPicker.cell + 2,
  );

  /// Shows selection handles only for touch-made selections, and not for an
  /// empty field's caret unless requested by a long press.
  void _handleSelectionChanged(TextSelection selection, SelectionChangedCause? cause) {
    final show =
        cause != SelectionChangedCause.keyboard &&
        _selectionGestures.shouldShowSelectionToolbar &&
        // Not under a mouse: a right click opens the menu, with no handles.
        _selectionGestures.shouldShowSelectionHandles &&
        widget.enabled &&
        (cause == SelectionChangedCause.longPress || _controller.text.isNotEmpty);
    if (show != _showHandles) setState(() => _showHandles = show);
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final boxed = widget.variant == KTextFieldVariant.boxed;
    final focused = _focusNode.hasFocus;
    final style = (boxed ? theme.typography.item : theme.typography.body)
        .copyWith(color: colors.ink)
        .merge(widget.style);
    final placeholderStyle = style.copyWith(color: colors.inkMuted).merge(widget.placeholderStyle);
    final selection = DefaultSelectionStyle.of(context);

    Widget field = EditableText(
      key: editableTextKey,
      controller: _controller,
      focusNode: _focusNode,
      style: style,
      cursorColor: widget.cursorColor ?? selection.cursorColor ?? colors.accentInk,
      backgroundCursorColor: colors.inkFaint,
      cursorWidth: 1.5,
      selectionColor: focused ? (selection.selectionColor ?? colors.selection) : null,
      selectionControls: kTextSelectionControls,
      showSelectionHandles: _showHandles,
      onSelectionChanged: _handleSelectionChanged,
      contextMenuBuilder: widget.contextMenu ? kTextContextMenu : null,
      textAlign: widget.textAlign,
      autofocus: widget.autofocus,
      readOnly: widget.readOnly || !widget.enabled,
      obscureText: widget.obscureText,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      expands: widget.expands,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onEditingComplete: widget.onEditingComplete,
      onTapOutside: widget.onTapOutside,
      scrollPadding: widget.scrollPadding,
      rendererIgnoresPointer: true,
      mouseCursor: MouseCursor.defer,
    );

    if (widget.placeholder case final placeholder?) {
      field = Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => _controller.text.isEmpty
                    ? Text(
                        placeholder,
                        style: placeholderStyle,
                        textAlign: widget.textAlign,
                        maxLines: widget.maxLines ?? (widget.expands ? null : 1),
                        overflow: TextOverflow.ellipsis,
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
          field,
        ],
      );
    }

    field = _selectionGestures.buildGestureDetector(behavior: HitTestBehavior.translucent, child: field);

    if (boxed) field = _box(context, field);

    final region = MouseRegion(
      cursor: widget.enabled ? SystemMouseCursors.text : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: TextFieldTapRegion(
        child: IgnorePointer(
          ignoring: !widget.enabled,
          child: Semantics(
            label: widget.semanticLabel,
            identifier: widget.semanticIdentifier,
            hint: widget.placeholder,
            enabled: widget.enabled,
            // A screen reader's tap goes to the field, as a finger's does;
            // the field takes its text and selection only once focused.
            onTap: widget.enabled ? _focusNode.requestFocus : null,
            onFocus: widget.enabled ? _focusNode.requestFocus : null,
            child: Opacity(opacity: widget.enabled ? 1 : 0.5, child: field),
          ),
        ),
      ),
    );
    return OverlayPortal(
      controller: _emojiPanel,
      overlayChildBuilder: _emojiOverlay,
      child: CallbackShortcuts(
        bindings: {
          if (_canTypeEmoji) ...{
            const SingleActivator(LogicalKeyboardKey.period, control: true): _toggleEmoji,
            const SingleActivator(LogicalKeyboardKey.semicolon, control: true): _toggleEmoji,
          },
          if (_emojiPanel.isShowing) const SingleActivator(LogicalKeyboardKey.escape): _closeEmoji,
        },
        child: region,
      ),
    );
  }

  Widget _box(BuildContext context, Widget field) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final focused = _focusNode.hasFocus;
    final error = widget.errorText;
    final multiline = widget.maxLines != 1;
    // A well: the sunken fill says where to type, with no edge until it is
    // typed in or wrong, so a field is no heavier than the controls beside
    // it. At high contrast it keeps an edge of the contrast edges reach.
    final high = theme.scheme.contrast == KContrast.high;
    final edge = error != null
        ? colors.dangerInk
        : focused
        ? colors.focus
        : !high
        ? colors.ruleStrong.withValues(alpha: 0)
        : _hovered
        ? colors.ink.withValues(alpha: 0.6)
        : colors.ruleStrong;
    final fill = focused
        ? colors.surfaceRaised
        : _hovered
        ? Color.alphaBlend(colors.stateLayer(const {WidgetState.hovered}, on: colors.ink), colors.surfaceSunken)
        : colors.surfaceSunken;
    final box = AnimatedContainer(
      duration: KMotion.of(context).fast,
      constraints: BoxConstraints(minHeight: theme.density.controlHeight),
      padding: EdgeInsets.symmetric(horizontal: KSpace.s8, vertical: multiline ? KSpace.s8 : 0),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: const BorderRadius.all(KRadius.control),
        border: Border.all(color: edge),
        // A second pixel of edge while focused, outside, so nothing moves.
        boxShadow: [if (focused || error != null) BoxShadow(color: edge, spreadRadius: 1)],
      ),
      // Aligned within, not by the container: a container with an alignment
      // grows to fill a bounded parent, and a field in a window's bar would
      // stand as tall as the bar.
      child: Align(
        alignment: multiline ? Alignment.topLeft : Alignment.centerLeft,
        heightFactor: 1,
        child: Row(
          crossAxisAlignment: multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            if (widget.leading case final leading?) ...[
              IconTheme.merge(
                data: IconThemeData(color: colors.inkMuted, size: theme.density.iconSize),
                child: leading,
              ),
              const SizedBox(width: KSpace.s8),
            ],
            Expanded(child: field),
            if (widget.trailing case final trailing?) ...[
              const SizedBox(width: KSpace.s8),
              IconTheme.merge(
                data: IconThemeData(color: colors.inkMuted, size: theme.density.iconSize),
                child: trailing,
              ),
            ],
          ],
        ),
      ),
    );
    if (error == null) return box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        box,
        const SizedBox(height: KSpace.s4),
        Text(error, style: theme.typography.caption.copyWith(color: colors.dangerInk)),
      ],
    );
  }
}

/// Positions a field's emoji picker below its caret, or above if there's no
/// room below, kept off the window edges.
class _UnderCaret extends SingleChildLayoutDelegate {
  const _UnderCaret(this.caret);

  final Rect caret;

  static const _gap = KSpace.s4;
  static const _margin = KSpace.s8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.deflate(const EdgeInsets.all(_margin)).loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    var y = caret.bottom + _gap;
    if (y + child.height > size.height - _margin && caret.top - _gap - child.height >= _margin) {
      y = caret.top - _gap - child.height;
    }
    return Offset(
      caret.left.clamp(_margin, math.max(_margin, size.width - _margin - child.width)),
      y.clamp(_margin, math.max(_margin, size.height - _margin - child.height)),
    );
  }

  @override
  bool shouldRelayout(_UnderCaret old) => caret != old.caret;
}

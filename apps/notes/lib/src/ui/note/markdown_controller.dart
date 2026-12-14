import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/markdown/markdown.dart' as md;
import '../core/markdown_spans.dart';
import 'markdown_editing.dart';

/// A note's text as it is edited: markdown, drawn as it reads except where the
/// caret is, whose markers show so they can be edited.
///
/// The text is never changed by the drawing, so what is saved is exactly what
/// was typed.
class MarkdownController extends TextEditingController {
  MarkdownController({required this.focusNode, this.titleStyle, super.text});

  /// The field's focus: a note no one is typing in shows no markers at all.
  final FocusNode focusNode;

  /// How a `# ` heading, the note's title, is drawn.
  final TextStyle? titleStyle;

  // Moving the caret redraws; the text it is in has not changed.
  String? _parsed;
  List<md.Block> _blocks = const [];

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    if (!identical(_parsed, text)) {
      _blocks = md.parseMarkdown(text);
      _parsed = text;
    }
    return markdownSpans(
      text,
      style: style ?? const TextStyle(),
      colors: KlakuTheme.of(context).colors,
      blocks: _blocks,
      reveal: focusNode.hasFocus ? selection : null,
      composing: withComposing && value.isComposingRangeValid ? value.composing : null,
      onToggleTask: (checkboxStart) => value = toggleTask(value, checkboxStart),
      titleStyle: titleStyle,
    );
  }
}

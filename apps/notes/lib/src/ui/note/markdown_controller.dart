import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/markdown/markdown.dart' as md;
import '../core/markdown_spans.dart';
import 'markdown_editing.dart';

/// Controller for editing a note's text: markdown rendered as formatted, except
/// around the caret, where the markers are shown so they can be edited.
///
/// Rendering never changes the text, so what's saved is exactly what was typed.
class MarkdownController extends TextEditingController {
  MarkdownController({required this.focusNode, this.titleStyle, super.text});

  /// The field's focus node. A note nobody is typing in shows no markers.
  final FocusNode focusNode;

  /// The style for level-1 `# ` headings, the note's title.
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

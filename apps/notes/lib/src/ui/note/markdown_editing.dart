import 'package:flutter/services.dart';

import '../../domain/markdown/markdown.dart' as md;

/// Markdown-aware editing operations: Ctrl+B and Ctrl+I, continuing lists, and
/// toggling checkboxes. Each takes the field's current value and returns the
/// next one.

/// Wraps the selection in [marker] (`**`, `*`), or removes it if already
/// wrapped, as Ctrl+B and Ctrl+I do. With nothing selected, inserts an empty
/// pair with the caret between, and a second press removes it.
TextEditingValue toggleWrap(TextEditingValue value, String marker) {
  final selection = value.selection;
  if (!selection.isValid) return value;
  final text = value.text;
  final (start, end) = (selection.start, selection.end);
  final char = marker.codeUnitAt(0);
  final m = marker.length;

  // `*` against `**x**` is not wrapped in `*`, but `***x***` is in both.
  int run(int from, int step) {
    var n = 0;
    for (var i = from; i >= 0 && i < text.length && text.codeUnitAt(i) == char; i += step) {
      n++;
    }
    return n;
  }

  bool wraps(int before, int after) => (before == m || before == 3) && (after == m || after == 3);

  if (wraps(run(start - 1, -1), run(end, 1))) {
    return TextEditingValue(
      text: text.replaceRange(end, end + m, '').replaceRange(start - m, start, ''),
      selection: TextSelection(baseOffset: start - m, extentOffset: end - m),
    );
  }
  final selected = text.substring(start, end);
  if (selected.length >= 2 * m && wraps(run(start, 1), run(end - 1, -1))) {
    return TextEditingValue(
      text: text.replaceRange(start, end, selected.substring(m, selected.length - m)),
      selection: TextSelection(baseOffset: start, extentOffset: end - 2 * m),
    );
  }
  return TextEditingValue(
    text: text.replaceRange(start, end, '$marker$selected$marker'),
    selection: TextSelection(baseOffset: start + m, extentOffset: end + m),
  );
}

/// Toggles the task whose `[ ]` starts at [checkboxStart].
TextEditingValue toggleTask(TextEditingValue value, int checkboxStart) {
  final at = checkboxStart + 1;
  final checked = value.text[at] != ' ';
  return value.copyWith(text: value.text.replaceRange(at, at + 1, checked ? ' ' : 'x'));
}

final _listLine = RegExp(r'^([ \t]*)(?:([-*+])|(\d{1,9})([.)]))([ \t]+)(\[[ xX]\][ \t]+)?');
final _quoteLine = RegExp(r'^[ \t]*>[ \t]?');

/// Enter in a list item starts the next item (numbered on, and unchecked for
/// tasks); Enter in an empty item ends the list instead. Quotes continue the
/// same way. Any other edit passes through unchanged.
class ContinueListsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final selection = oldValue.selection;
    if (!selection.isValid) return newValue;
    final caret = selection.start;
    final typedNewline =
        newValue.text == oldValue.text.replaceRange(selection.start, selection.end, '\n') &&
        newValue.selection == TextSelection.collapsed(offset: caret + 1);
    if (!typedNewline) return newValue;

    final text = oldValue.text;
    final lineStart = caret == 0 ? 0 : text.lastIndexOf('\n', caret - 1) + 1;
    final newline = text.indexOf('\n', caret);
    final lineEnd = newline < 0 ? text.length : newline;
    final line = text.substring(lineStart, lineEnd);
    final match = _listLine.firstMatch(line) ?? _quoteLine.firstMatch(line);
    // Enter before the marker, or inside fenced code, is only a newline.
    if (match == null || caret < lineStart + match.end || _inCode(text, caret)) return newValue;

    if (line.substring(match.end).trim().isEmpty && selection.end >= lineEnd) {
      // An empty item: the list ends here, and the marker goes.
      return TextEditingValue(
        text: text.replaceRange(lineStart, lineEnd, ''),
        selection: TextSelection.collapsed(offset: lineStart),
      );
    }
    final String prefix;
    if (match.pattern == _quoteLine) {
      prefix = match[0]!;
    } else {
      final number = match[3];
      final marker = number == null ? match[2]! : '${int.parse(number) + 1}${match[4]}';
      prefix = '${match[1]}$marker${match[5]}${match[6] == null ? '' : '[ ] '}';
    }
    final inserted = '\n$prefix';
    return TextEditingValue(
      text: text.replaceRange(selection.start, selection.end, inserted),
      selection: TextSelection.collapsed(offset: caret + inserted.length),
    );
  }

  bool _inCode(String text, int at) {
    bool inCode(List<md.Block> blocks) => blocks.any(
      (block) => switch (block) {
        md.CodeBlock(:final start, :final end) => start < at && at <= end,
        md.ListItem(:final children) || md.Quote(:final children) => inCode(children),
        _ => false,
      },
    );
    return inCode(md.parseMarkdown(text));
  }
}

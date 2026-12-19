import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/ui/core/markdown_spans.dart';
import 'package:klaku_ui/klaku_ui.dart';

const _ink = Color(0xFF201F1E);
const _body = TextStyle(color: _ink, fontSize: 15);
final _colors = KColors.light;

/// The size hidden markers are drawn at: too small to see or take room.
final _hidden = lessThan(0.01);

/// Each piece of the spans' text with the style it ends up with; a marker
/// drawn as a widget is `<bullet>` or `<checkbox>`.
List<(String, TextStyle)> pieces(TextSpan root) => [
  for (final child in root.children!)
    switch (child) {
      TextSpan(:final text, :final style) => (text!, _body.merge(style)),
      MarkerSpan(:final style, :final child) => (child is MouseRegion ? '<checkbox>' : '<bullet>', _body.merge(style)),
      _ => throw StateError('$child'),
    },
];

TextStyle styleOf(TextSpan root, String piece) => pieces(root).firstWhere((p) => p.$1 == piece).$2;

void main() {
  test('every character of the source is kept, in order', () {
    const source =
        '# Title *x*\n\n- [x] done\n> `q`\n\n| a | b |\n|---|---|\n| 1 | 2 |\n```\ncode\n```\n![i](u) \\* end';
    // A marker drawn as a widget is one character of the text, as an
    // editable field counts it.
    final plain = markdownSpans(source, style: _body, colors: _colors).toPlainText();
    expect(plain.length, source.length);
    for (var i = 0; i < source.length; i++) {
      if (plain[i] != '\uFFFC') expect(plain[i], source[i], reason: 'at $i');
    }
  });

  test('words take their style, and markers are hidden', () {
    final spans = markdownSpans('a **bold** and *it*', style: _body, colors: _colors);
    expect(pieces(spans).map((p) => p.$1), ['a ', '**', 'bold', '**', ' and ', '*', 'it', '*']);
    expect(styleOf(spans, 'bold').fontWeight, FontWeight.w700);
    expect(styleOf(spans, '**').fontSize, _hidden);
    expect(styleOf(spans, 'it').fontStyle, FontStyle.italic);
    expect(styleOf(spans, 'a ').color, _ink);
  });

  test('hidden markers take no room', () {
    double width(TextSpan span) {
      final painter = TextPainter(text: span, textDirection: TextDirection.ltr)..layout();
      addTearDown(painter.dispose);
      return painter.width;
    }

    // The same words in the same styles, the markers left out: inline code is
    // in the monospace face.
    final code = _body.merge(KTypography.standard.prose(15).code);
    expect(
      width(markdownSpans('a `b` [c](https://d.e)', style: _body, colors: _colors)),
      closeTo(
        width(
          TextSpan(
            style: _body,
            children: [
              const TextSpan(text: 'a '),
              TextSpan(text: 'b', style: code),
              const TextSpan(text: ' c'),
            ],
          ),
        ),
        0.1,
      ),
    );
  });

  test('the caret shows the markers of what it touches, and only those', () {
    const source = 'a **bold** and *it*';
    TextStyle star(int caret, String piece) => styleOf(
      markdownSpans(
        source,
        style: _body,
        colors: _colors,
        reveal: TextSelection.collapsed(offset: caret),
      ),
      piece,
    );
    // Inside, and against either end, of the bold.
    for (final caret in [2, 5, 10]) {
      expect(star(caret, '**').color, _colors.inkFaint, reason: 'caret at $caret');
      expect(star(caret, '*').fontSize, _hidden, reason: 'caret at $caret');
    }
    expect(star(1, '**').fontSize, _hidden);
    // A selection across both shows both.
    final both = markdownSpans(
      source,
      style: _body,
      colors: _colors,
      reveal: const TextSelection(baseOffset: 0, extentOffset: source.length),
    );
    expect([styleOf(both, '**').fontSize, styleOf(both, '*').fontSize], [15, 15]);
  });

  test('a heading shows its # while the caret is on its line', () {
    expect(styleOf(markdownSpans('# Big\nnext', style: _body, colors: _colors), '# ').fontSize, _hidden);
    final editing = markdownSpans(
      '# Big\nnext',
      style: _body,
      colors: _colors,
      reveal: const TextSelection.collapsed(offset: 4),
    );
    expect(styleOf(editing, '# ').fontSize, greaterThan(15));
  });

  test('fences are hidden outside the code, their lines kept', () {
    const source = 'before\n```\ncode\n```\nafter';
    final hidden = pieces(markdownSpans(source, style: _body, colors: _colors))
        .where((p) => p.$2.fontSize! < 0.01)
        .map((p) => p.$1);
    expect(hidden.join('|'), '```|```');
    final editing = markdownSpans(
      source,
      style: _body,
      colors: _colors,
      reveal: const TextSelection.collapsed(offset: 12),
    );
    expect(pieces(editing).where((p) => p.$2.fontSize! < 0.01), isEmpty);
  });

  test('a bullet is a dot and a task a checkbox, standing in for one character each', () {
    final spans = markdownSpans('- [ ] task\n* plain\n1. one\n> quote', style: _body, colors: _colors);
    expect(pieces(spans).map((p) => p.$1), contains('<checkbox>'));
    // A task's box is its bullet.
    expect(pieces(spans).where((p) => p.$1 == '<bullet>'), hasLength(1));
    expect(styleOf(spans, '-').fontSize, _hidden);
    expect(styleOf(spans, ' ]').fontSize, _hidden);
    // Numbers and quote bars read as typed.
    for (final piece in ['1.', '> ']) {
      expect(styleOf(spans, piece).fontSize, isNot(_hidden), reason: piece);
    }
  });

  test('the raw marker shows while the caret is against it', () {
    TextSpan at(int caret) => markdownSpans(
      '- [ ] task',
      style: _body,
      colors: _colors,
      reveal: TextSelection.collapsed(offset: caret),
    );
    expect(pieces(at(0)).map((p) => p.$1), containsAllInOrder(['-', '<checkbox>']));
    expect(pieces(at(3)).map((p) => p.$1), contains('[ ]'));
    // Typing the task keeps it drawn.
    expect(pieces(at(9)).map((p) => p.$1), contains('<checkbox>'));
    expect(styleOf(at(9), '-').fontSize, _hidden);
  });

  test('a TextPainter is told the size of each drawn marker', () {
    final spans = markdownSpans('- [ ] a\n- b', style: _body, colors: _colors);
    final painter = TextPainter(text: spans, textDirection: TextDirection.ltr)
      ..setPlaceholderDimensions(markerDimensions(spans))
      ..layout();
    addTearDown(painter.dispose);
    expect(markerDimensions(spans), hasLength(2));
  });

  test('headings grow, and a done task is struck through', () {
    final heading = markdownSpans('# Big', style: _body, colors: _colors);
    expect(styleOf(heading, 'Big').fontSize, greaterThan(15));
    final task = markdownSpans('- [x] milk', style: _body, colors: _colors);
    expect(styleOf(task, 'milk').decoration, TextDecoration.lineThrough);
  });

  test('a link inside struck text keeps both lines', () {
    final spans = markdownSpans('~~see https://a.b~~', style: _body, colors: _colors);
    final decoration = styleOf(spans, 'https://a.b').decoration!;
    expect(decoration.contains(TextDecoration.lineThrough) && decoration.contains(TextDecoration.underline), isTrue);
  });

  test('the composing range is underlined', () {
    final spans = markdownSpans('abc', style: _body, colors: _colors, composing: const TextRange(start: 1, end: 2));
    expect(styleOf(spans, 'b').decoration, TextDecoration.underline);
  });

  test('a `# ` heading is drawn as the title; a plain first line is just words', () {
    const title = TextStyle(fontSize: 24, fontWeight: FontWeight.w300);
    expect(
      styleOf(
        markdownSpans('# Groceries\nmilk', style: _body, colors: _colors, titleStyle: title),
        'Groceries',
      ).fontSize,
      24,
    );
    expect(
      pieces(markdownSpans('Jane 07700 900123\nmilk', style: _body, colors: _colors, titleStyle: title))
          .first
          .$2
          .fontSize,
      isNot(24),
    );
    expect(
      styleOf(markdownSpans('## Aisle 3', style: _body, colors: _colors, titleStyle: title), 'Aisle 3').fontWeight,
      FontWeight.w700,
      reason: 'lower headings stay bold',
    );
  });
}

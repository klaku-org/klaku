import 'package:flutter/foundation.dart';

/// What a note's markdown is made of, each part knowing where it sits in the
/// note's text.
///
/// Every offset is into the source exactly as typed, so an editor can style
/// the characters a node covers, and a renderer can tell which part of the
/// text a drawn block stands for. `end` is exclusive throughout.

/// A run of lines: a heading, a paragraph, a list item, a table…
@immutable
sealed class Block {
  const Block(this.start, this.end);

  final int start;
  final int end;
}

/// `# Title`: [markerEnd] is where the `#`s and the space after them stop.
final class Heading extends Block {
  const Heading(super.start, super.end, {required this.level, required this.markerEnd, required this.content});

  final int level;
  final int markerEnd;
  final List<Inline> content;
}

final class Paragraph extends Block {
  const Paragraph(super.start, super.end, {required this.content});

  final List<Inline> content;
}

/// `- item`, `1. item` or `- [ ] task`, holding blocks of its own: a nested
/// list is a list item inside a list item.
final class ListItem extends Block {
  const ListItem(
    super.start,
    super.end, {
    required this.markerStart,
    required this.markerEnd,
    required this.ordered,
    required this.children,
    this.checkbox,
  });

  /// The `-`, `*`, `+`, `1.` or `1)` alone, without the space after it.
  final int markerStart;
  final int markerEnd;
  final bool ordered;
  final Checkbox? checkbox;
  final List<Block> children;
}

/// The `[ ]` or `[x]` that makes a list item a task.
@immutable
final class Checkbox {
  const Checkbox(this.start, this.end, {required this.checked});

  final int start;
  final int end;
  final bool checked;
}

/// `> quoted`, holding blocks of its own. [markers] are the `>`s, one per
/// line, each with the space after it when there is one.
final class Quote extends Block {
  const Quote(super.start, super.end, {required this.markers, required this.children});

  final List<({int start, int end})> markers;
  final List<Block> children;
}

/// A fenced block of code, its fences included in [start]..[end]. The code
/// itself is [codeStart]..[codeEnd]; an unclosed fence runs to the end.
final class CodeBlock extends Block {
  const CodeBlock(super.start, super.end, {required this.info, required this.codeStart, required this.codeEnd});

  /// What follows the opening fence, usually a language name.
  final String info;
  final int codeStart;
  final int codeEnd;
}

/// A GitHub-style table: a header row, the `---` row under it, and the body.
final class Table extends Block {
  const Table(
    super.start,
    super.end, {
    required this.header,
    required this.delimiter,
    required this.alignments,
    required this.rows,
  });

  final TableRow header;

  /// The `|---|:---:|` row.
  final ({int start, int end}) delimiter;
  final List<TableAlignment> alignments;
  final List<TableRow> rows;
}

enum TableAlignment { none, left, center, right }

@immutable
final class TableRow {
  const TableRow(this.start, this.end, {required this.cells});

  final int start;
  final int end;
  final List<TableCell> cells;
}

/// The words of one cell, without the pipes around it.
@immutable
final class TableCell {
  const TableCell(this.start, this.end, {required this.content});

  final int start;
  final int end;
  final List<Inline> content;
}

/// `---`, `***` or `___`.
final class Rule extends Block {
  const Rule(super.start, super.end);
}

/// Something within a line or paragraph.
@immutable
sealed class Inline {
  const Inline(this.start, this.end);

  final int start;
  final int end;
}

/// Words with nothing special about them.
final class Plain extends Inline {
  const Plain(super.start, super.end);
}

/// `\*`: a backslash and the character it keeps literal.
final class Escape extends Inline {
  const Escape(super.start, super.end);
}

/// `` `code` ``, its code being [codeStart]..[codeEnd].
final class Code extends Inline {
  const Code(super.start, super.end, {required this.codeStart, required this.codeEnd});

  final int codeStart;
  final int codeEnd;
}

/// Inlines between an opening and a closing marker: the markers are
/// [start]..[contentStart] and [contentEnd]..[end], either of which may be
/// empty (a bare `https://` link has no markers at all).
sealed class Span extends Inline {
  const Span(super.start, super.end, {required this.contentStart, required this.contentEnd, required this.children});

  final int contentStart;
  final int contentEnd;
  final List<Inline> children;
}

/// `*this*` or `_this_`.
final class Emphasis extends Span {
  const Emphasis(
    super.start,
    super.end, {
    required super.contentStart,
    required super.contentEnd,
    required super.children,
  });
}

/// `**this**` or `__this__`.
final class Strong extends Span {
  const Strong(
    super.start,
    super.end, {
    required super.contentStart,
    required super.contentEnd,
    required super.children,
  });
}

/// `~~this~~`.
final class Strikethrough extends Span {
  const Strikethrough(
    super.start,
    super.end, {
    required super.contentStart,
    required super.contentEnd,
    required super.children,
  });
}

/// `[words](url)`, `<url>`, or a bare `https://…`.
final class Link extends Span {
  const Link(
    super.start,
    super.end, {
    required super.contentStart,
    required super.contentEnd,
    required super.children,
    required this.url,
  });

  final String url;
}

/// `![alt](url)`, the alt text being [altStart]..[altEnd].
final class Image extends Inline {
  const Image(super.start, super.end, {required this.altStart, required this.altEnd, required this.url});

  final int altStart;
  final int altEnd;
  final String url;
}

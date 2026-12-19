import 'package:flutter/foundation.dart';

/// The node types of a note's markdown, each knowing where it sits in the
/// note's text.
///
/// Every offset indexes the source exactly as typed, so an editor can style the
/// characters a node covers, and a renderer can tell which part of the text a
/// drawn block represents. `end` is always exclusive.

/// A block-level element spanning one or more lines: a heading, a paragraph, a
/// list item, a table, …
@immutable
sealed class Block {
  const Block(this.start, this.end);

  final int start;
  final int end;
}

/// `# Title`. [markerEnd] is where the `#` characters and the following space
/// end.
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

/// `- item`, `1. item` or `- [ ] task`, containing its own blocks: a nested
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

  /// The marker itself (`-`, `*`, `+`, `1.` or `1)`), excluding the following
  /// space.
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

/// `> quoted`, containing its own blocks. [markers] are the `>` characters, one
/// per line, each including its following space if present.
final class Quote extends Block {
  const Quote(super.start, super.end, {required this.markers, required this.children});

  final List<({int start, int end})> markers;
  final List<Block> children;
}

/// A fenced code block. [start]..[end] includes the fences; the code itself is
/// [codeStart]..[codeEnd]. An unclosed fence runs to the end of the source.
final class CodeBlock extends Block {
  const CodeBlock(super.start, super.end, {required this.info, required this.codeStart, required this.codeEnd});

  /// The text after the opening fence, usually a language name.
  final String info;
  final int codeStart;
  final int codeEnd;
}

/// A GitHub-style table: a header row, the `---` delimiter row, and the body
/// rows.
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

  /// The `|---|:---:|` delimiter row.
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

/// One cell's content, without the surrounding pipes.
@immutable
final class TableCell {
  const TableCell(this.start, this.end, {required this.content});

  final int start;
  final int end;
  final List<Inline> content;
}

/// A thematic break: `---`, `***` or `___`.
final class Rule extends Block {
  const Rule(super.start, super.end);
}

/// An element within a line or paragraph.
@immutable
sealed class Inline {
  const Inline(this.start, this.end);

  final int start;
  final int end;
}

/// Plain text.
final class Plain extends Inline {
  const Plain(super.start, super.end);
}

/// A backslash escape, `\*`: the backslash and the character it makes literal.
final class Escape extends Inline {
  const Escape(super.start, super.end);
}

/// An inline code span, `` `code` ``, with the code at [codeStart]..[codeEnd].
final class Code extends Inline {
  const Code(super.start, super.end, {required this.codeStart, required this.codeEnd});

  final int codeStart;
  final int codeEnd;
}

/// Inlines between an opening and closing marker. The markers are
/// [start]..[contentStart] and [contentEnd]..[end]; either may be empty (a bare
/// `https://` link has no markers).
sealed class Span extends Inline {
  const Span(super.start, super.end, {required this.contentStart, required this.contentEnd, required this.children});

  final int contentStart;
  final int contentEnd;
  final List<Inline> children;
}

/// Emphasis: `*this*` or `_this_`.
final class Emphasis extends Span {
  const Emphasis(
    super.start,
    super.end, {
    required super.contentStart,
    required super.contentEnd,
    required super.children,
  });
}

/// Strong emphasis: `**this**` or `__this__`.
final class Strong extends Span {
  const Strong(
    super.start,
    super.end, {
    required super.contentStart,
    required super.contentEnd,
    required super.children,
  });
}

/// Strikethrough: `~~this~~`.
final class Strikethrough extends Span {
  const Strikethrough(
    super.start,
    super.end, {
    required super.contentStart,
    required super.contentEnd,
    required super.children,
  });
}

/// A link: `[text](url)`, `<url>`, or a bare `https://…`.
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

/// An image, `![alt](url)`, with the alt text at [altStart]..[altEnd].
final class Image extends Inline {
  const Image(super.start, super.end, {required this.altStart, required this.altEnd, required this.url});

  final int altStart;
  final int altEnd;
  final String url;
}

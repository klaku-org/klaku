import 'block_parser.dart';
import 'nodes.dart';

export 'block_parser.dart' show parseMarkdown;
export 'nodes.dart';

/// The plain text of [inlines] with markup removed: `**milk** and _eggs_`
/// becomes `milk and eggs`, and an image becomes its alt text.
String plainText(String source, List<Inline> inlines) {
  final out = StringBuffer();
  void write(List<Inline> inlines) {
    for (final inline in inlines) {
      switch (inline) {
        case Plain(:final start, :final end):
          out.write(source.substring(start, end));
        case Escape(:final start, :final end):
          out.write(source.substring(start + 1, end));
        case Code(:final codeStart, :final codeEnd):
          out.write(source.substring(codeStart, codeEnd));
        case Image(:final altStart, :final altEnd):
          out.write(source.substring(altStart, altEnd));
        case Span(:final children):
          write(children);
      }
    }
  }

  write(inlines);
  return out.toString();
}

/// The first non-empty line of [source] as plain text, without markdown:
/// `# **Groceries**` gives `Groceries`, `- [ ] milk` gives `milk`.
String? markdownTitle(String source) {
  String? firstLine(String text) {
    for (final line in text.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  String? fromBlocks(List<Block> blocks) {
    for (final block in blocks) {
      final title = switch (block) {
        Heading(:final content) || Paragraph(:final content) => firstLine(plainText(source, content)),
        ListItem(:final children) || Quote(:final children) => fromBlocks(children),
        CodeBlock(:final codeStart, :final codeEnd) => firstLine(source.substring(codeStart, codeEnd)),
        Table(:final header) => firstLine(
          [for (final cell in header.cells) plainText(source, cell.content)].where((c) => c.isNotEmpty).join(' · '),
        ),
        Rule() => null,
      };
      if (title != null) return title;
    }
    return null;
  }

  return fromBlocks(parseMarkdown(source));
}

/// The note's title, if it has one: a level-1 `# ` heading as its first block,
/// as plain text. A note that starts any other way has no title, however its
/// first line reads: that line is the start of its text, not a name for it.
String? markdownHeading(String source) {
  for (final block in parseMarkdown(source)) {
    if (block case Heading(level: 1, :final content)) {
      final title = plainText(source, content).trim();
      return title.isEmpty ? null : title;
    }
    return null;
  }
  return null;
}

/// What a tile shows of a note: its title, if it has one ([markdownHeading]),
/// and the text after it as plain words on one line, cut at [length]
/// characters with an ellipsis.
({String? title, String excerpt}) markdownSummary(String source, {int length = 200}) {
  final words = <String>[];
  void add(String text) {
    final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (line.isNotEmpty) words.add(line);
  }

  void fromBlocks(List<Block> blocks) {
    for (final block in blocks) {
      switch (block) {
        case Heading(:final content) || Paragraph(:final content):
          add(plainText(source, content));
        case ListItem(:final children) || Quote(:final children):
          fromBlocks(children);
        case CodeBlock(:final codeStart, :final codeEnd):
          add(source.substring(codeStart, codeEnd));
        case Table(:final header, :final rows):
          for (final row in [header, ...rows]) {
            for (final cell in row.cells) {
              add(plainText(source, cell.content));
            }
          }
        case Rule():
          break;
      }
    }
  }

  final blocks = parseMarkdown(source);
  final title = markdownHeading(source);
  fromBlocks(title == null ? blocks : blocks.skip(1).toList());
  final excerpt = words.join(' ');
  return (title: title, excerpt: excerpt.length > length ? '${excerpt.substring(0, length).trimRight()}…' : excerpt);
}

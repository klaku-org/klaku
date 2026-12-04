import 'block_parser.dart';
import 'nodes.dart';

export 'block_parser.dart' show parseMarkdown;
export 'nodes.dart';

/// What [inlines] say once their markers are gone: `**milk** and _eggs_` is
/// `milk and eggs`, and an image is its alt text.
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

/// The first line of [source] with words on it, as it reads without its
/// markdown: `# **Groceries**` is `Groceries`, `- [ ] milk` is `milk`.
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
        Table(:final header) =>
          firstLine([for (final cell in header.cells) plainText(source, cell.content)].where((c) => c.isNotEmpty).join(' · ')),
        Rule() => null,
      };
      if (title != null) return title;
    }
    return null;
  }

  return fromBlocks(parseMarkdown(source));
}

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/domain/markdown/markdown.dart';

/// The inlines of [source]'s only block, each formatted as
/// `Type(text it covers)`.
List<String> inlines(String source) {
  final block = parseMarkdown(source).single;
  final content = switch (block) {
    Heading(:final content) || Paragraph(:final content) => content,
    _ => throw StateError('not a leaf: $block'),
  };
  return describe(source, content);
}

List<String> describe(String source, List<Inline> inlines) => [
  for (final inline in inlines)
    switch (inline) {
      Span(:final children) =>
        '${inline.runtimeType}(${source.substring(inline.start, inline.end)}: ${describe(source, children).join(', ')})',
      _ => '${inline.runtimeType}(${source.substring(inline.start, inline.end)})',
    },
];

String slice(String source, ({int start, int end}) range) => source.substring(range.start, range.end);

void main() {
  group('inlines', () {
    test('emphasis, strong and strikethrough', () {
      expect(inlines('Buy **milk** and _eggs_, ~~bread~~'), [
        'Plain(Buy )',
        'Strong(**milk**: Plain(milk))',
        'Plain( and )',
        'Emphasis(_eggs_: Plain(eggs))',
        'Plain(, )',
        'Strikethrough(~~bread~~: Plain(bread))',
      ]);
    });

    test('nested emphasis', () {
      expect(inlines('***both*** and *a **b** c*'), [
        'Emphasis(***both***: Strong(**both**: Plain(both)))',
        'Plain( and )',
        'Emphasis(*a **b** c*: Plain(a ), Strong(**b**: Plain(b)), Plain( c))',
      ]);
    });

    test('stars and underscores that are only words', () {
      expect(inlines('snake_case_name and 2 * 3 * 4'), ['Plain(snake_case_name and 2 * 3 * 4)']);
      expect(inlines('**unclosed'), ['Plain(**unclosed)']);
    });

    test('code keeps its insides literal', () {
      expect(inlines('run `a *b* c` now'), ['Plain(run )', 'Code(`a *b* c`)', 'Plain( now)']);
      expect(inlines('``has ` tick``'), ['Code(``has ` tick``)']);
    });

    test('escapes', () {
      expect(inlines(r'\*not emphasis\*'), [r'Escape(\*)', 'Plain(not emphasis)', r'Escape(\*)']);
    });

    test('links and images', () {
      const source = 'see [the **docs**](https://x.y/a_(b) "t") and ![a cat](cat.png)';
      final paragraph = parseMarkdown(source).single as Paragraph;
      expect(describe(source, paragraph.content), [
        'Plain(see )',
        'Link([the **docs**](https://x.y/a_(b) "t"): Plain(the ), Strong(**docs**: Plain(docs)))',
        'Plain( and )',
        'Image(![a cat](cat.png))',
      ]);
      expect((paragraph.content[1] as Link).url, 'https://x.y/a_(b)');
      final image = paragraph.content[3] as Image;
      expect((image.url, source.substring(image.altStart, image.altEnd)), ('cat.png', 'a cat'));
    });

    test('bare and bracketed urls', () {
      const source = 'at https://x.y/path, (www.z.com) or <mailto:a@b.c>';
      final links = (parseMarkdown(source).single as Paragraph).content.whereType<Link>().toList();
      expect(
        [for (final l in links) source.substring(l.start, l.end)],
        ['https://x.y/path', 'www.z.com', '<mailto:a@b.c>'],
      );
      expect([for (final l in links) l.url], ['https://x.y/path', 'https://www.z.com', 'mailto:a@b.c']);
    });

    test('a [[wiki link]] is words, for now', () {
      expect(inlines('see [[Other note]]'), ['Plain(see [[Other note]])']);
    });

    test('emphasis across the lines of a paragraph', () {
      expect(inlines('*one\ntwo*'), ['Emphasis(*one\ntwo*: Plain(one\ntwo))']);
    });
  });

  group('blocks', () {
    test('a heading and where its words start', () {
      const source = '## Groceries *today*';
      final heading = parseMarkdown(source).single as Heading;
      expect(heading.level, 2);
      expect(source.substring(heading.markerEnd), 'Groceries *today*');
      expect(describe(source, heading.content), ['Plain(Groceries )', 'Emphasis(*today*: Plain(today))']);
      expect(parseMarkdown('#hashtag').single, isA<Paragraph>());
    });

    test('list items, nested, with tasks', () {
      const source = '- one\n- [x] done **well**\n  - nested *b*\n3. three';
      final items = parseMarkdown(source).cast<ListItem>();
      expect([for (final i in items) source.substring(i.markerStart, i.markerEnd)], ['-', '-', '3.']);
      expect([for (final i in items) i.ordered], [false, false, true]);

      final task = items[1];
      expect(source.substring(task.start, task.end), '- [x] done **well**\n  - nested *b*');
      expect(task.checkbox!.checked, isTrue);
      expect(source.substring(task.checkbox!.start, task.checkbox!.end), '[x]');
      final [words as Paragraph, nested as ListItem] = task.children;
      expect(describe(source, words.content), ['Plain(done )', 'Strong(**well**: Plain(well))']);
      expect(describe(source, (nested.children.single as Paragraph).content), [
        'Plain(nested )',
        'Emphasis(*b*: Plain(b))',
      ]);
    });

    test('a list item runs on over an unindented line', () {
      const source = '- first\nstill first\n\nafter';
      final [item as ListItem, after as Paragraph] = parseMarkdown(source);
      expect(source.substring(item.start, item.end), '- first\nstill first');
      expect(source.substring(after.start, after.end), 'after');
    });

    test('quotes hold blocks, with every marker found', () {
      const source = '> quoted *q*\n> - item';
      final quote = parseMarkdown(source).single as Quote;
      expect([for (final m in quote.markers) slice(source, m)], ['> ', '> ']);
      final [paragraph as Paragraph, item as ListItem] = quote.children;
      expect(describe(source, paragraph.content), ['Plain(quoted )', 'Emphasis(*q*: Plain(q))']);
      expect(source.substring(item.markerStart, item.markerEnd), '-');
    });

    test('fenced code is not read', () {
      const source = '```dart\nfinal *a* = 1;\n```\nafter';
      final [code as CodeBlock, after as Paragraph] = parseMarkdown(source);
      expect(code.info, 'dart');
      expect(source.substring(code.codeStart, code.codeEnd), 'final *a* = 1;');
      expect(source.substring(code.start, code.end), '```dart\nfinal *a* = 1;\n```');
      expect(source.substring(after.start, after.end), 'after');
    });

    test('an unclosed fence runs to the end', () {
      const source = '```\ncode';
      final code = parseMarkdown(source).single as CodeBlock;
      expect(source.substring(code.codeStart, code.codeEnd), 'code');
    });

    test('tables', () {
      const source = '| Item | Qty |\n|:-----|----:|\n| **milk** | 2 |\nafter';
      final [table as Table, after as Paragraph] = parseMarkdown(source);
      expect(table.alignments, [TableAlignment.left, TableAlignment.right]);
      expect([for (final c in table.header.cells) source.substring(c.start, c.end)], ['Item', 'Qty']);
      expect(slice(source, table.delimiter), '|:-----|----:|');
      final row = table.rows.single;
      expect(describe(source, row.cells[0].content), ['Strong(**milk**: Plain(milk))']);
      expect(source.substring(after.start, after.end), 'after');
    });

    test('a line with a pipe but no delimiter row is a paragraph', () {
      expect(parseMarkdown('a | b\nc | d').single, isA<Paragraph>());
    });

    test('rules, and a rule is not a list', () {
      expect(parseMarkdown('---').single, isA<Rule>());
      expect(parseMarkdown('* * *').single, isA<Rule>());
    });

    test('a block interrupts a paragraph', () {
      expect(parseMarkdown('words\n- item\n# heading').map((b) => b.runtimeType), [Paragraph, ListItem, Heading]);
    });

    test('Windows line endings stay out of every block', () {
      const source = '# a\r\nb\r\n';
      final [heading as Heading, paragraph as Paragraph] = parseMarkdown(source);
      expect(source.substring(heading.start, heading.end), '# a');
      expect(source.substring(paragraph.start, paragraph.end), 'b');
    });
  });

  test('any text parses, every node inside its parent and in order', () {
    final random = Random(7);
    const alphabet = [
      'a',
      ' ',
      '\n',
      '*',
      '_',
      '~',
      '`',
      '[',
      ']',
      '(',
      ')',
      '!',
      '<',
      '>',
      '#',
      '-',
      '1.',
      '|',
      '\\',
      ':',
      '\r',
      '\t',
      'http://a.b',
      '[ ] ',
    ];
    for (var round = 0; round < 3000; round++) {
      final source = [for (var i = random.nextInt(60); i > 0; i--) alphabet[random.nextInt(alphabet.length)]].join();
      void inRange(int start, int end, int from, int to) {
        expect(
          start <= end && start >= from && end <= to,
          isTrue,
          reason: '$start..$end outside $from..$to in ${jsonEncode(source)}',
        );
      }

      void checkInlines(List<Inline> inlines, int from, int to) {
        var at = from;
        for (final inline in inlines) {
          inRange(inline.start, inline.end, at, to);
          at = inline.end;
          if (inline is Span) {
            inRange(inline.contentStart, inline.contentEnd, inline.start, inline.end);
            checkInlines(inline.children, inline.contentStart, inline.contentEnd);
          }
        }
      }

      void checkBlocks(List<Block> blocks, int from, int to) {
        var at = from;
        for (final block in blocks) {
          inRange(block.start, block.end, at, to);
          at = block.end;
          switch (block) {
            case Heading(:final content) || Paragraph(:final content):
              checkInlines(content, block.start, block.end);
            case ListItem(:final children) || Quote(:final children):
              checkBlocks(children, block.start, block.end);
            case Table(:final header, :final rows):
              for (final row in [header, ...rows]) {
                for (final cell in row.cells) {
                  checkInlines(cell.content, cell.start, cell.end);
                }
              }
            case CodeBlock() || Rule():
          }
        }
      }

      checkBlocks(parseMarkdown(source), 0, source.length);
      markdownTitle(source);
    }
  });

  group('markdownTitle', () {
    test('reads the first line without its markers', () {
      expect(markdownTitle('\n# **Groceries** _today_\nmilk'), 'Groceries today');
      expect(markdownTitle('- [ ] call [Sam](tel:1)'), 'call Sam');
      expect(markdownTitle('> *quoted*'), 'quoted');
      expect(markdownTitle('---\n\nafter the rule'), 'after the rule');
      expect(markdownTitle('   '), isNull);
    });
  });

  group('markdownSummary', () {
    test('a title, and the words after it without their markers', () {
      final summary = markdownSummary('# Groceries\n- [x] **milk**\n- eggs\n\n> ask _Sam_');
      expect(summary.title, 'Groceries');
      expect(summary.excerpt, 'milk eggs ask Sam');
    });

    test('a text with no title is all excerpt, and a long one is cut', () {
      expect(markdownSummary('Just a line\n\n> quoted\n- [x] done'), (title: null, excerpt: 'Just a line quoted done'));
      expect(markdownSummary('a' * 300).excerpt, '${'a' * 200}…');
    });
  });
}

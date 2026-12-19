import 'inline_parser.dart';
import 'nodes.dart';

/// A line of the source, or what remains of one inside a quote or list item
/// after its `>` or indent is removed. Always a contiguous slice.
typedef _Line = ({int start, int end});

/// Parses [source] into blocks, line by line.
///
/// Close to GitHub-flavored Markdown for what notes are likely to contain, and
/// lenient elsewhere: any list marker starts a list, even mid-paragraph; `---`
/// under a line is a rule, never a heading; indented code is plain text.
List<Block> parseMarkdown(String source) {
  final lines = <_Line>[];
  var start = 0;
  while (true) {
    final newline = source.indexOf('\n', start);
    final end = newline < 0 ? source.length : newline;
    // A file written on Windows keeps its `\r`s, out of every line's reach.
    lines.add((start: start, end: end > start && source.codeUnitAt(end - 1) == 0x0D ? end - 1 : end));
    if (newline < 0) break;
    start = newline + 1;
  }
  return _BlockParser(source).parse(lines);
}

final _heading = RegExp(r'^ {0,3}(#{1,6})(?:[ \t]+|$)');
final _rule = RegExp(r'^ {0,3}([-*_])(?:[ \t]*\1){2,}[ \t]*$');
final _fence = RegExp(r'^ {0,3}(`{3,}|~{3,})(.*)$');
final _quote = RegExp(r'^ {0,3}>[ \t]?');
final _listMarker = RegExp(r'^[ \t]*([-*+]|\d{1,9}[.)])(?=[ \t]|$)');
final _checkbox = RegExp(r'^\[([ xX])\](?=[ \t]|$)');
final _delimiterRow = RegExp(r'^ {0,3}\|?[ \t]*:?-+:?[ \t]*(?:\|[ \t]*:?-+:?[ \t]*)*\|?[ \t]*$');

class _BlockParser {
  _BlockParser(this.source);

  final String source;

  String _text(_Line line) => source.substring(line.start, line.end);

  bool _isBlank(_Line line) => _text(line).trim().isEmpty;

  int _indent(_Line line) {
    var i = line.start;
    while (i < line.end && (source.codeUnitAt(i) == 0x20 || source.codeUnitAt(i) == 0x09)) {
      i++;
    }
    return i - line.start;
  }

  List<Block> parse(List<_Line> lines) {
    final blocks = <Block>[];
    var i = 0;
    while (i < lines.length) {
      final line = lines[i];
      if (_isBlank(line)) {
        i++;
        continue;
      }
      final text = _text(line);
      final (block, next) = switch (text) {
        _ when _fence.hasMatch(text) && _fenceOpening(text) != null => _codeBlock(lines, i),
        _ when _heading.hasMatch(text) => (_headingAt(line), i + 1),
        _ when _rule.hasMatch(text) => (Rule(line.start, line.end), i + 1),
        _ when _quote.hasMatch(text) => _quoteAt(lines, i),
        _ when _listMarker.hasMatch(text) => _listItem(lines, i),
        _ when _tableStartsAt(lines, i) => _table(lines, i),
        _ => _paragraph(lines, i),
      };
      blocks.add(block);
      i = next;
    }
    return blocks;
  }

  /// Whether the line at [i] starts a new block, which ends a preceding
  /// paragraph.
  bool _startsBlock(List<_Line> lines, int i) {
    final text = _text(lines[i]);
    return (_fence.hasMatch(text) && _fenceOpening(text) != null) ||
        _heading.hasMatch(text) ||
        _rule.hasMatch(text) ||
        _quote.hasMatch(text) ||
        _listMarker.hasMatch(text) ||
        _tableStartsAt(lines, i);
  }

  Block _headingAt(_Line line) {
    final match = _heading.firstMatch(_text(line))!;
    final markerEnd = line.start + match.end;
    return Heading(
      line.start,
      line.end,
      level: match[1]!.length,
      markerEnd: markerEnd,
      content: parseInlines(InlineSource(source, [(start: markerEnd, end: line.end)])),
    );
  }

  (Block, int) _paragraph(List<_Line> lines, int i) {
    final content = <_Line>[];
    var j = i;
    while (j < lines.length && !_isBlank(lines[j]) && (j == i || !_startsBlock(lines, j))) {
      final line = lines[j];
      content.add((start: line.start + _indent(line), end: line.end));
      j++;
    }
    return (Paragraph(lines[i].start, lines[j - 1].end, content: parseInlines(InlineSource(source, content))), j);
  }

  /// The fence's character run and info string, or null if the line only looks
  /// like a fence (a backtick fence's info string can't contain a backtick).
  ({String fence, String info})? _fenceOpening(String text) {
    final match = _fence.firstMatch(text)!;
    final fence = match[1]!;
    final info = match[2]!.trim();
    if (fence.startsWith('`') && info.contains('`')) return null;
    return (fence: fence, info: info);
  }

  (Block, int) _codeBlock(List<_Line> lines, int i) {
    final (:fence, :info) = _fenceOpening(_text(lines[i]))!;
    final closing = RegExp('^ {0,3}${RegExp.escape(fence[0])}{${fence.length},}[ \\t]*\$');
    var close = i + 1;
    while (close < lines.length && !closing.hasMatch(_text(lines[close]))) {
      close++;
    }
    final closed = close < lines.length;
    final codeStart = i + 1 < lines.length ? lines[i + 1].start : lines[i].end;
    final lastCode = closed ? close - 1 : lines.length - 1;
    final codeEnd = lastCode > i ? lines[lastCode].end : codeStart;
    final end = closed ? lines[close].end : lines.last.end;
    return (
      CodeBlock(lines[i].start, end, info: info, codeStart: codeStart, codeEnd: codeEnd),
      closed ? close + 1 : lines.length,
    );
  }

  (Block, int) _quoteAt(List<_Line> lines, int i) {
    final markers = <({int start, int end})>[];
    final inner = <_Line>[];
    var j = i;
    while (j < lines.length) {
      final line = lines[j];
      final text = _text(line);
      final match = _quote.firstMatch(text);
      if (match != null) {
        markers.add((start: line.start + text.indexOf('>'), end: line.start + match.end));
        inner.add((start: line.start + match.end, end: line.end));
      } else if (!_isBlank(line) && !_isBlank(inner.last) && !_startsBlock(lines, j)) {
        // A line run on from a quoted paragraph without its `>`.
        inner.add(line);
      } else {
        break;
      }
      j++;
    }
    return (Quote(lines[i].start, lines[j - 1].end, markers: markers, children: parse(inner)), j);
  }

  (Block, int) _listItem(List<_Line> lines, int i) {
    final line = lines[i];
    final text = _text(line);
    final match = _listMarker.firstMatch(text)!;
    final marker = match[1]!;
    final markerEnd = line.start + match.end;
    final markerStart = markerEnd - marker.length;
    var spaces = 0;
    while (markerEnd + spaces < line.end && const [0x20, 0x09].contains(source.codeUnitAt(markerEnd + spaces))) {
      spaces++;
    }
    // Where the item's words start, counted from the start of the line; its
    // other lines belong to it if they are indented at least as far.
    final width = markerEnd - line.start + (spaces == 0 || spaces > 4 ? 1 : spaces);
    var first = (start: (line.start + width).clamp(line.start, line.end), end: line.end);

    Checkbox? checkbox;
    if (_checkbox.firstMatch(_text(first)) case final box?) {
      checkbox = Checkbox(first.start, first.start + 3, checked: box[1] != ' ');
      first = (start: first.start + 3, end: first.end);
      first = (start: first.start + _indent(first), end: first.end);
    }

    final inner = <_Line>[first];
    var last = i;
    var j = i + 1;
    while (j < lines.length) {
      final next = lines[j];
      if (_isBlank(next)) {
        j++;
        continue;
      }
      if (_indent(next) >= width) {
        for (var blank = last + 1; blank < j; blank++) {
          inner.add((start: lines[blank].end, end: lines[blank].end));
        }
        inner.add((start: next.start + width, end: next.end));
      } else if (last == j - 1 && !_startsBlock(lines, j) && !_isBlank(inner.last)) {
        // A line run on from the item's words without the indent.
        inner.add(next);
      } else {
        break;
      }
      last = j;
      j++;
    }
    return (
      ListItem(
        line.start,
        lines[last].end,
        markerStart: markerStart,
        markerEnd: markerEnd,
        ordered: !const ['-', '*', '+'].contains(marker),
        checkbox: checkbox,
        children: parse(inner),
      ),
      last + 1,
    );
  }

  bool _tableStartsAt(List<_Line> lines, int i) {
    if (i + 1 >= lines.length) return false;
    final header = _text(lines[i]);
    final delimiter = _text(lines[i + 1]);
    return header.contains('|') &&
        delimiter.contains('|') &&
        _delimiterRow.hasMatch(delimiter) &&
        _cells(lines[i]).length == _cells(lines[i + 1]).length;
  }

  (Block, int) _table(List<_Line> lines, int i) {
    final alignments = [
      for (final cell in _cells(lines[i + 1]))
        switch ((source.startsWith(':', cell.start), source.startsWith(':', cell.end - 1))) {
          (true, true) => TableAlignment.center,
          (true, false) => TableAlignment.left,
          (false, true) => TableAlignment.right,
          _ => TableAlignment.none,
        },
    ];
    var j = i + 2;
    while (j < lines.length && !_isBlank(lines[j]) && _text(lines[j]).contains('|') && !_startsBlock(lines, j)) {
      j++;
    }
    return (
      Table(
        lines[i].start,
        lines[j - 1].end,
        header: _row(lines[i]),
        delimiter: lines[i + 1],
        alignments: alignments,
        rows: [for (var row = i + 2; row < j; row++) _row(lines[row])],
      ),
      j,
    );
  }

  TableRow _row(_Line line) => TableRow(
    line.start,
    line.end,
    cells: [
      for (final cell in _cells(line))
        TableCell(cell.start, cell.end, content: parseInlines(InlineSource(source, [cell]))),
    ],
  );

  /// The cells of a table row, each trimmed, split at every unescaped pipe.
  /// Leading and trailing pipes are optional.
  List<_Line> _cells(_Line line) {
    final bounds = <int>[line.start - 1];
    for (var i = line.start; i < line.end; i++) {
      final c = source.codeUnitAt(i);
      if (c == 0x5C) {
        i++;
      } else if (c == 0x7C) {
        bounds.add(i);
      }
    }
    bounds.add(line.end);
    final cells = <_Line>[];
    for (var k = 0; k < bounds.length - 1; k++) {
      var start = bounds[k] + 1;
      var end = bounds[k + 1];
      while (start < end && source.codeUnitAt(start) <= 0x20) {
        start++;
      }
      while (end > start && source.codeUnitAt(end - 1) <= 0x20) {
        end--;
      }
      final outer = k == 0 || k == bounds.length - 2;
      // Nothing before the first pipe, or after the last, is no cell.
      if (outer && start == end && bounds.length > 2) continue;
      cells.add((start: start, end: end));
    }
    return cells;
  }
}

import 'nodes.dart';

/// Text gathered from a block's lines, with each character's offset in the
/// source. A block's lines lose their `>` markers and indents before inlines
/// are parsed, so a character's position in [text] differs from its position in
/// the note.
class InlineSource {
  InlineSource(String source, List<({int start, int end})> lines)
    : text = [for (final line in lines) source.substring(line.start, line.end)].join('\n'),
      _offsets = [
        for (final (i, line) in lines.indexed) ...[
          for (var at = line.start; at < line.end; at++) at,
          // The newline joining two lines is the one ending the first.
          if (i < lines.length - 1) line.end,
        ],
      ];

  final String text;
  final List<int> _offsets;

  int _start(int i) => i < _offsets.length ? _offsets[i] : _end(i);

  /// The source offset just after the character before [i], so a node never
  /// spans what was stripped from the start of the next line.
  int _end(int i) => i == 0 ? (_offsets.isEmpty ? 0 : _offsets[0]) : _offsets[i - 1] + 1;
}

/// Parses the inlines of [source]: code, links, images, escapes and emphasis.
///
/// Emphasis follows CommonMark's delimiter rules, so `snake_case_name` and
/// `2 * 3 * 4` stay as typed. Reference links and raw HTML aren't parsed and
/// stay plain text.
List<Inline> parseInlines(InlineSource source) => _InlineParser(source).parse(0, source.text.length);

class _InlineParser {
  _InlineParser(this.source) : text = source.text;

  final InlineSource source;
  final String text;

  List<Inline> parse(int from, int to) {
    final pieces = <_Piece>[];
    var plainFrom = from;
    void flush(int at) {
      if (at > plainFrom) pieces.add(_Node(Plain(source._start(plainFrom), source._end(at))));
    }

    var i = from;
    while (i < to) {
      final c = text.codeUnitAt(i);
      final (piece, next) = switch (c) {
        _backslash => _escape(i, to),
        _backtick => _code(i, to),
        _bang when i + 1 < to && text.codeUnitAt(i + 1) == _openBracket => _linkOrImage(i, to, image: true),
        _openBracket => _linkOrImage(i, to, image: false),
        _lessThan => _angleLink(i, to),
        _star || _underscore || _tilde => _delimiterRun(i, to),
        _ when _bareUrlAt(i, from) => _bareUrl(i, to),
        _ => (null, i + 1),
      };
      if (piece != null) {
        flush(i);
        pieces.add(piece);
        plainFrom = next;
      }
      i = next;
    }
    flush(to);
    _processEmphasis(pieces);
    return _toInlines(pieces);
  }

  (_Piece?, int) _escape(int i, int to) {
    if (i + 1 < to && _isPunctuation(text.codeUnitAt(i + 1))) {
      return (_Node(Escape(source._start(i), source._end(i + 2))), i + 2);
    }
    return (null, i + 1);
  }

  (_Piece?, int) _code(int i, int to) {
    final length = _runLength(i, to, _backtick);
    var j = i + length;
    while (j < to) {
      if (text.codeUnitAt(j) != _backtick) {
        j++;
        continue;
      }
      final closing = _runLength(j, to, _backtick);
      if (closing == length) {
        return (
          _Node(
            Code(
              source._start(i),
              source._end(j + length),
              codeStart: source._start(i + length),
              codeEnd: source._end(j),
            ),
          ),
          j + length,
        );
      }
      j += closing;
    }
    return (null, i + length);
  }

  /// Parses `[text](url)` or `![alt](url)`, where the URL may be wrapped in
  /// `<>` and followed by a quoted title.
  (_Piece?, int) _linkOrImage(int i, int to, {required bool image}) {
    final open = image ? i + 1 : i;
    final close = _closingBracket(open, to);
    if (close == null || close + 1 >= to || text.codeUnitAt(close + 1) != _openParen) return (null, open + 1);
    final destination = _destination(close + 2, to);
    if (destination == null) return (null, open + 1);
    final (:url, :end) = destination;
    if (image) {
      return (
        _Node(
          Image(
            source._start(i),
            source._end(end),
            altStart: source._start(open + 1),
            altEnd: source._end(close),
            url: url,
          ),
        ),
        end,
      );
    }
    final children = parse(open + 1, close);
    // Links do not hold links.
    if (_holdsLink(children)) return (null, open + 1);
    return (
      _Node(
        Link(
          source._start(i),
          source._end(end),
          contentStart: source._start(open + 1),
          contentEnd: source._end(close),
          children: children,
          url: url,
        ),
      ),
      end,
    );
  }

  bool _holdsLink(List<Inline> inlines) =>
      inlines.any((inline) => inline is Link || (inline is Span && _holdsLink(inline.children)));

  /// The `]` matching the `[` at [open], skipping escapes, code spans and
  /// nested brackets.
  int? _closingBracket(int open, int to) {
    var depth = 0;
    var j = open;
    while (j < to) {
      final c = text.codeUnitAt(j);
      if (c == _backslash) {
        j += 2;
        continue;
      }
      if (c == _backtick) {
        final (code, next) = _code(j, to);
        j = code == null ? j + _runLength(j, to, _backtick) : next;
        continue;
      }
      if (c == _openBracket) depth++;
      if (c == _closeBracket && --depth == 0) return j;
      j++;
    }
    return null;
  }

  /// Parses what follows `](`: a URL, an optional title, and the closing `)`.
  ({String url, int end})? _destination(int from, int to) {
    var j = _skipSpaces(from, to);
    String url;
    if (j < to && text.codeUnitAt(j) == _lessThan) {
      final close = text.indexOf('>', j + 1);
      if (close < 0 || close >= to || text.substring(j + 1, close).contains('\n')) return null;
      url = text.substring(j + 1, close);
      j = close + 1;
    } else {
      final urlStart = j;
      var parens = 0;
      while (j < to) {
        final c = text.codeUnitAt(j);
        if (c == _backslash && j + 1 < to) {
          j += 2;
          continue;
        }
        if (_isSpace(c)) break;
        if (c == _openParen) parens++;
        if (c == _closeParen && parens-- == 0) break;
        j++;
      }
      url = text.substring(urlStart, j);
    }
    j = _skipSpaces(j, to);
    if (j < to && const [_quote, _apostrophe, _openParen].contains(text.codeUnitAt(j))) {
      final closer = text.codeUnitAt(j) == _openParen ? _closeParen : text.codeUnitAt(j);
      final close = text.indexOf(String.fromCharCode(closer), j + 1);
      if (close < 0 || close >= to) return null;
      j = _skipSpaces(close + 1, to);
    }
    if (j >= to || text.codeUnitAt(j) != _closeParen) return null;
    return (url: url, end: j + 1);
  }

  /// Parses an autolink: `<https://…>` or `<someone@example.com>`.
  (_Piece?, int) _angleLink(int i, int to) {
    final close = text.indexOf('>', i + 1);
    if (close < 0 || close >= to) return (null, i + 1);
    final inside = text.substring(i + 1, close);
    final isUrl = RegExp(r'^[A-Za-z][A-Za-z0-9+.\-]{1,31}:[^\s<>]*$').hasMatch(inside);
    final isEmail = !isUrl && RegExp(r'^[^\s<>@:]+@[^\s<>@]+\.[^\s<>@]+$').hasMatch(inside);
    if (!isUrl && !isEmail) return (null, i + 1);
    final contentStart = source._start(i + 1);
    final contentEnd = source._end(close);
    return (
      _Node(
        Link(
          source._start(i),
          source._end(close + 1),
          contentStart: contentStart,
          contentEnd: contentEnd,
          children: [Plain(contentStart, contentEnd)],
          url: isEmail ? 'mailto:$inside' : inside,
        ),
      ),
      close + 1,
    );
  }

  static final _bareUrlStart = RegExp(r'https?://|www\.');

  /// Whether a bare URL (without brackets) starts at [i], at the beginning of a
  /// word.
  bool _bareUrlAt(int i, int from) {
    final c = text.codeUnitAt(i);
    if (c != 0x68 /* h */ && c != 0x77 /* w */ ) return false;
    if (i > from && !_isSpace(text.codeUnitAt(i - 1)) && !'(*_~'.contains(text[i - 1])) return false;
    return text.startsWith(_bareUrlStart, i);
  }

  (_Piece?, int) _bareUrl(int i, int to) {
    var j = i;
    while (j < to && !_isSpace(text.codeUnitAt(j)) && text.codeUnitAt(j) != _lessThan) {
      j++;
    }
    // Trailing punctuation ends the sentence, not the url; so does a `)` that
    // closes a bracket opened before the url.
    while (j > i) {
      final last = text[j - 1];
      if ('?!.,:*_~\'"'.contains(last)) {
        j--;
      } else if (last == ')' &&
          '('.allMatches(text.substring(i, j)).length < ')'.allMatches(text.substring(i, j)).length) {
        j--;
      } else {
        break;
      }
    }
    final url = text.substring(i, j);
    if (!url.contains('.') || url.endsWith('://') || url == 'www.') return (null, i + 1);
    final start = source._start(i);
    final end = source._end(j);
    return (
      _Node(
        Link(
          start,
          end,
          contentStart: start,
          contentEnd: end,
          children: [Plain(start, end)],
          url: url.startsWith('www.') ? 'https://$url' : url,
        ),
      ),
      j,
    );
  }

  /// Parses a run of `*`, `_` or `~`, which may open or close emphasis
  /// depending on the characters around it.
  (_Piece?, int) _delimiterRun(int i, int to) {
    final c = text.codeUnitAt(i);
    final length = _runLength(i, to, c);
    final before = i == 0 ? _newline : text.codeUnitAt(i - 1);
    final after = i + length >= text.length ? _newline : text.codeUnitAt(i + length);
    final leftFlanking = !_isSpace(after) && (!_isPunctuation(after) || _isSpace(before) || _isPunctuation(before));
    final rightFlanking = !_isSpace(before) && (!_isPunctuation(before) || _isSpace(after) || _isPunctuation(after));
    final bool canOpen;
    final bool canClose;
    if (c == _underscore) {
      canOpen = leftFlanking && (!rightFlanking || _isPunctuation(before));
      canClose = rightFlanking && (!leftFlanking || _isPunctuation(after));
    } else {
      canOpen = leftFlanking;
      canClose = rightFlanking;
    }
    return (_Delimiter(c, i, i + length, canOpen: canOpen, canClose: canClose), i + length);
  }

  /// CommonMark's "process emphasis" algorithm: each closer, in order, pairs
  /// with the nearest matching opener, and everything between becomes one node.
  void _processEmphasis(List<_Piece> pieces) {
    var closerAt = 0;
    while (closerAt < pieces.length) {
      final closer = pieces[closerAt];
      if (closer is! _Delimiter || !closer.canClose) {
        closerAt++;
        continue;
      }
      int? openerAt;
      for (var j = closerAt - 1; j >= 0; j--) {
        final opener = pieces[j];
        if (opener is! _Delimiter || !opener.canOpen || opener.char != closer.char) continue;
        if (closer.char == _tilde) {
          if (opener.length != 2 || closer.length != 2) continue;
        } else if ((opener.canClose || closer.canOpen) &&
            (opener.originalLength + closer.originalLength) % 3 == 0 &&
            !(opener.originalLength % 3 == 0 && closer.originalLength % 3 == 0)) {
          continue;
        }
        openerAt = j;
        break;
      }
      if (openerAt == null) {
        closerAt++;
        continue;
      }
      final opener = pieces[openerAt] as _Delimiter;
      final use = closer.char == _tilde ? 2 : (opener.length >= 2 && closer.length >= 2 ? 2 : 1);
      final start = opener.end - use;
      final end = closer.start + use;
      final children = _toInlines(pieces.sublist(openerAt + 1, closerAt));
      final (s, e, cs, ce) = (
        source._start(start),
        source._end(end),
        source._start(opener.end),
        source._end(closer.start),
      );
      final node = switch ((closer.char, use)) {
        (_tilde, _) => Strikethrough(s, e, contentStart: cs, contentEnd: ce, children: children),
        (_, 2) => Strong(s, e, contentStart: cs, contentEnd: ce, children: children),
        _ => Emphasis(s, e, contentStart: cs, contentEnd: ce, children: children),
      };
      opener.end -= use;
      closer.start += use;
      pieces.replaceRange(openerAt + 1, closerAt, [_Node(node)]);
      closerAt = openerAt + 2;
      if (closer.length == 0) pieces.removeAt(closerAt);
      if (opener.length == 0) {
        pieces.removeAt(openerAt);
        closerAt--;
      }
    }
  }

  /// Converts [pieces] to inlines, treating unmatched delimiters as plain text.
  List<Inline> _toInlines(List<_Piece> pieces) {
    final inlines = <Inline>[];
    for (final piece in pieces) {
      final inline = switch (piece) {
        _Node(:final inline) => inline,
        _Delimiter() => Plain(source._start(piece.start), source._end(piece.end)),
      };
      // Neighbouring words are one run.
      final last = inlines.lastOrNull;
      if (inline is Plain && last is Plain && last.end == inline.start) {
        inlines.last = Plain(last.start, inline.end);
      } else {
        inlines.add(inline);
      }
    }
    return inlines;
  }

  int _runLength(int i, int to, int c) {
    var j = i;
    while (j < to && text.codeUnitAt(j) == c) {
      j++;
    }
    return j - i;
  }

  int _skipSpaces(int j, int to) {
    while (j < to && _isSpace(text.codeUnitAt(j))) {
      j++;
    }
    return j;
  }
}

sealed class _Piece {}

final class _Node extends _Piece {
  _Node(this.inline);
  final Inline inline;
}

/// A run of `*`, `_` or `~` not yet matched. [start] and [end] index into the
/// gathered text and shrink as openers and closers are consumed.
final class _Delimiter extends _Piece {
  _Delimiter(this.char, this.start, this.end, {required this.canOpen, required this.canClose})
    : originalLength = end - start;

  final int char;
  int start;
  int end;
  final bool canOpen;
  final bool canClose;
  final int originalLength;

  int get length => end - start;
}

const _newline = 0x0A;
const _bang = 0x21;
const _quote = 0x22;
const _apostrophe = 0x27;
const _openParen = 0x28;
const _closeParen = 0x29;
const _star = 0x2A;
const _lessThan = 0x3C;
const _openBracket = 0x5B;
const _backslash = 0x5C;
const _closeBracket = 0x5D;
const _underscore = 0x5F;
const _backtick = 0x60;
const _tilde = 0x7E;

bool _isSpace(int c) => c == 0x20 || c == 0x09 || c == _newline || c == 0x0D || c == 0xA0;

bool _isPunctuation(int c) =>
    (c >= 0x21 && c <= 0x2F) || (c >= 0x3A && c <= 0x40) || (c >= 0x5B && c <= 0x60) || (c >= 0x7B && c <= 0x7E);

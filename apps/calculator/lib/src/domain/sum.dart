import 'package:flutter/foundation.dart';

import 'exact.dart';
import 'number_format.dart';

/// What a sum comes to, as far as it is written.
sealed class Evaluation {
  const Evaluation();
}

/// A sum worked out. [worked] is false for a number alone, which needs no
/// answer under it.
@immutable
class Value extends Evaluation {
  const Value(this.value, {this.worked = true});

  final Exact value;
  final bool worked;

  @override
  bool operator ==(Object other) => other is Value && other.value == value && other.worked == worked;

  @override
  int get hashCode => Object.hash(value, worked);

  @override
  String toString() => 'Value($value)';
}

/// A sum not finished yet, `12 +`, or nothing at all: no answer, but nothing
/// wrong either.
class Incomplete extends Evaluation {
  const Incomplete();

  @override
  String toString() => 'Incomplete()';
}

/// A sum that has no answer, and [message] says why, to a person.
@immutable
class Invalid extends Evaluation {
  const Invalid(this.message);

  final String message;

  static const notASum = Invalid('Not a sum');
  static const divisionByZero = Invalid("Can't divide by zero");

  @override
  bool operator ==(Object other) => other is Invalid && other.message == message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'Invalid($message)';
}

/// Works out [source]: numbers with `+ − × ÷`, `%`, brackets and signs, the
/// ASCII `- * /` too, by the usual precedence.
///
/// - `x%` is x hundredths, but after `+` or `−` it is that share of what
///   comes before it, as on a till: `200 + 10%` is 220.
/// - A number before a bracket multiplies it: `2(3 + 4)` is 14.
/// - Brackets left open at the end are closed: `(2 + 3` is 5.
/// - Commas between thousands are read past: `1,000`.
Evaluation evaluate(String source) {
  final tokens = _tokenize(source);
  if (tokens == null) return Invalid.notASum;
  if (tokens.isEmpty) return const Incomplete();
  try {
    final parser = _Parser(tokens);
    final (value, _) = parser.sum();
    if (!parser.atEnd) return Invalid.notASum;
    return Value(value, worked: tokens.length > 1);
  } on _Incomplete {
    return const Incomplete();
  } on _Invalid {
    return Invalid.notASum;
  } on UnsupportedError {
    return Invalid.divisionByZero;
  }
}

/// [source] spaced as it reads best: `12 + 3 × (−4)`, a space either side of
/// an operator and none inside brackets or after a sign. As it was, if it
/// is not made of a sum's parts.
String tidy(String source) {
  final tokens = _tokenize(source);
  if (tokens == null) return source;
  final buffer = StringBuffer();
  for (final (i, token) in tokens.indexed) {
    final binary = token.kind == _Kind.operator && i > 0 && _endsOperand(tokens[i - 1]);
    if (binary) {
      buffer.write(' ${token.text} ');
    } else {
      buffer.write(token.text);
    }
  }
  return buffer.toString();
}

/// Whether a `+` or `−` after [token] would be between two operands rather
/// than a sign.
bool _endsOperand(_Token token) =>
    token.kind == _Kind.number || token.kind == _Kind.close || token.kind == _Kind.percent;

enum _Kind { number, operator, percent, open, close }

class _Token {
  const _Token(this.kind, this.text, [this.value]);

  final _Kind kind;

  /// As it is shown: operators in their own signs, `×` for `*`.
  final String text;
  final Exact? value;
}

final _number = RegExp(r'(\d[\d,]*)?(\.\d*)?([eE][+\-−]?\d+)?');

const _operators = {
  '+': '+',
  '-': minus,
  minus: minus,
  '*': '×',
  '×': '×',
  'x': '×',
  '/': '÷',
  '÷': '÷',
};

/// [source] in tokens; null if something in it is not a sum's.
List<_Token>? _tokenize(String source) {
  final tokens = <_Token>[];
  var i = 0;
  while (i < source.length) {
    final char = source[i];
    if (char.trim().isEmpty) {
      i += 1;
    } else if (_operators[char] case final op?) {
      tokens.add(_Token(_Kind.operator, op));
      i += 1;
    } else if (char == '%') {
      tokens.add(const _Token(_Kind.percent, '%'));
      i += 1;
    } else if (char == '(') {
      tokens.add(const _Token(_Kind.open, '('));
      i += 1;
    } else if (char == ')') {
      tokens.add(const _Token(_Kind.close, ')'));
      i += 1;
    } else {
      final match = _number.matchAsPrefix(source, i);
      final text = match?[0] ?? '';
      if (text.isEmpty) return null;
      final value = Exact.tryParse(text.replaceAll(',', '').replaceAll(minus, '-'));
      if (value == null) return null;
      tokens.add(_Token(_Kind.number, text, value));
      i += text.length;
    }
  }
  return tokens;
}

/// The end came where more was wanted.
class _Incomplete implements Exception {}

/// Something came where it cannot be.
class _Invalid implements Exception {}

/// A recursive descent over the tokens. Each level gives its value and
/// whether it was a percentage alone, which `+` and `−` take as a share.
class _Parser {
  _Parser(this.tokens);

  final List<_Token> tokens;
  var _at = 0;

  bool get atEnd => _at == tokens.length;

  _Token? get _next => atEnd ? null : tokens[_at];

  bool _nextIs(_Kind kind, [String? text]) => _next?.kind == kind && (text == null || _next?.text == text);

  (Exact, bool) sum() {
    var (left, percent) = _product();
    while (_nextIs(_Kind.operator, '+') || _nextIs(_Kind.operator, minus)) {
      final op = tokens[_at++].text;
      var (right, share) = _product();
      if (share) right = left * right;
      left = op == '+' ? left + right : left - right;
      percent = false;
    }
    return (left, percent);
  }

  (Exact, bool) _product() {
    var (left, percent) = _signed();
    while (true) {
      if (_nextIs(_Kind.operator, '×') || _nextIs(_Kind.operator, '÷')) {
        final op = tokens[_at++].text;
        final (right, _) = _signed();
        left = op == '×' ? left * right : left / right;
      } else if (_nextIs(_Kind.open)) {
        final (right, _) = _signed();
        left = left * right;
      } else {
        return (left, percent);
      }
      percent = false;
    }
  }

  (Exact, bool) _signed() {
    if (_nextIs(_Kind.operator, '+') || _nextIs(_Kind.operator, minus)) {
      final negate = tokens[_at++].text == minus;
      final (value, percent) = _signed();
      return (negate ? -value : value, percent);
    }
    var value = _operand();
    var percent = false;
    while (_nextIs(_Kind.percent)) {
      _at += 1;
      value = value / Exact.hundred;
      percent = true;
    }
    return (value, percent);
  }

  Exact _operand() {
    final token = _next;
    if (token == null) throw _Incomplete();
    _at += 1;
    switch (token.kind) {
      case _Kind.number:
        return token.value!;
      case _Kind.open:
        if (atEnd) throw _Incomplete();
        final (value, _) = sum();
        if (atEnd) return value;
        if (!_nextIs(_Kind.close)) throw _Invalid();
        _at += 1;
        return value;
      case _Kind.operator || _Kind.percent || _Kind.close:
        throw _Invalid();
    }
  }
}

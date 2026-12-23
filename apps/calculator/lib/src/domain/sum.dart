import 'package:flutter/foundation.dart';

import 'exact.dart';
import 'number_format.dart';

/// The result of evaluating a sum as far as it's been written.
sealed class Evaluation {
  const Evaluation();
}

/// A successfully evaluated sum. [worked] is false for a bare number, which
/// doesn't need a result shown under it.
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

/// A sum that isn't finished yet, like `12 +`, or is empty: no result, but no
/// error either.
class Incomplete extends Evaluation {
  const Incomplete();

  @override
  String toString() => 'Incomplete()';
}

/// Why a sum has no result.
enum InvalidReason {
  notASum('Not a sum'),
  divisionByZero("Can't divide by zero"),
  unfinished('Not finished');

  const InvalidReason(this.message);

  /// In English, for agents.
  final String message;
}

/// A sum with no result. [message] explains why, for display.
@immutable
class Invalid extends Evaluation {
  const Invalid(this.reason);

  final InvalidReason reason;

  /// Why, in English, for agents; a person reads it in their language.
  String get message => reason.message;

  static const notASum = Invalid(InvalidReason.notASum);
  static const divisionByZero = Invalid(InvalidReason.divisionByZero);
  static const unfinished = Invalid(InvalidReason.unfinished);

  @override
  bool operator ==(Object other) => other is Invalid && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'Invalid(${reason.name})';
}

/// Evaluates [source]: numbers with `+ − × ÷`, `%`, brackets and signs (ASCII
/// `- * /` are accepted too), using standard operator precedence.
///
/// - `x%` means x hundredths, but after `+` or `−` it means that percentage of
///   the preceding value, as on a cash register: `200 + 10%` is 220.
/// - A number directly before a bracket multiplies it: `2(3 + 4)` is 14.
/// - Brackets still open at the end are closed: `(2 + 3` is 5.
/// - Thousands separators are ignored: `1,000`.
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

/// Reformats [source] with standard spacing, e.g. `12 + 3 × (−4)`: one space on
/// each side of an operator, none inside brackets or after a sign. Returns
/// [source] unchanged if it isn't made of sum tokens.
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

/// Whether a `+` or `−` following [token] is a binary operator rather than a
/// sign.
bool _endsOperand(_Token token) =>
    token.kind == _Kind.number || token.kind == _Kind.close || token.kind == _Kind.percent;

enum _Kind { number, operator, percent, open, close }

class _Token {
  const _Token(this.kind, this.text, [this.value]);

  final _Kind kind;

  /// The display form, with operators in their typographic symbols (`×` for
  /// `*`).
  final String text;
  final Exact? value;
}

final _number = RegExp(r'(\d[\d,]*)?(\.\d*)?([eE][+\-−]?\d+)?');

const _operators = {'+': '+', '-': minus, minus: minus, '*': '×', '×': '×', 'x': '×', '/': '÷', '÷': '÷'};

/// Splits [source] into tokens. Returns null if it contains anything that isn't
/// part of a sum.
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

/// The input ended where more was expected.
class _Incomplete implements Exception {}

/// A token appeared where it isn't allowed.
class _Invalid implements Exception {}

/// A recursive-descent parser over the tokens. Each level returns its value and
/// whether it was a bare percentage, which `+` and `−` treat as a share of the
/// left operand.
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

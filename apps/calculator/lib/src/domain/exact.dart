import 'package:flutter/foundation.dart';

/// A number stored exactly, as a fraction of two arbitrary-size integers, so
/// 0.1 + 0.2 is 0.3 and 1 ÷ 3 × 3 is 1.
///
/// Always kept in lowest terms with the sign on the numerator, so equal numbers
/// have equal fractions.
@immutable
class Exact implements Comparable<Exact> {
  factory Exact(BigInt numerator, [BigInt? denominator]) {
    denominator ??= BigInt.one;
    if (denominator == BigInt.zero) throw ArgumentError.value(denominator, 'denominator', 'is zero');
    if (denominator.isNegative) {
      numerator = -numerator;
      denominator = -denominator;
    }
    final divisor = numerator.gcd(denominator);
    if (divisor > BigInt.one) {
      numerator ~/= divisor;
      denominator ~/= divisor;
    }
    return Exact._(numerator, denominator);
  }

  const Exact._(this.numerator, this.denominator);

  factory Exact.fromInt(int value) => Exact(BigInt.from(value));

  /// Parses a number as written in a sum: digits with at most one decimal point
  /// and an optional exponent, e.g. `1.5e-3`. Returns null if [source] isn't
  /// one.
  static Exact? tryParse(String source) {
    final match = _decimal.firstMatch(source);
    if (match == null) return null;
    final whole = match[1]!;
    final fraction = match[2] ?? '';
    if (whole.isEmpty && fraction.isEmpty) return null;
    final written = match[3] == null ? 0 : int.tryParse(match[3]!);
    // Beyond any sum worth working out, and slow to hold exactly.
    if (written == null || written.abs() > _maxExponent) return null;
    final exponent = written - fraction.length;
    final digits = BigInt.parse('${whole.isEmpty ? '0' : whole}$fraction');
    return exponent >= 0 ? Exact(digits * _ten.pow(exponent)) : Exact(digits, _ten.pow(-exponent));
  }

  static final _decimal = RegExp(r'^(\d*)(?:\.(\d*))?(?:[eE]([+-]?\d+))?$');
  static final _ten = BigInt.from(10);
  static const _maxExponent = 1000;

  static final zero = Exact._(BigInt.zero, BigInt.one);
  static final one = Exact._(BigInt.one, BigInt.one);
  static final hundred = Exact._(BigInt.from(100), BigInt.one);

  final BigInt numerator;
  final BigInt denominator;

  bool get isZero => numerator == BigInt.zero;
  bool get isNegative => numerator.isNegative;
  bool get isInteger => denominator == BigInt.one;

  Exact operator +(Exact other) =>
      Exact(numerator * other.denominator + other.numerator * denominator, denominator * other.denominator);

  Exact operator -(Exact other) =>
      Exact(numerator * other.denominator - other.numerator * denominator, denominator * other.denominator);

  Exact operator *(Exact other) => Exact(numerator * other.numerator, denominator * other.denominator);

  /// Throws [UnsupportedError] for a division by zero.
  Exact operator /(Exact other) {
    if (other.isZero) throw UnsupportedError('division by zero');
    return Exact(numerator * other.denominator, denominator * other.numerator);
  }

  Exact operator -() => Exact._(-numerator, denominator);

  Exact abs() => isNegative ? -this : this;

  /// Whether the decimal expansion ends, i.e. the denominator has no prime
  /// factors other than 2 and 5.
  bool get terminates {
    var rest = denominator;
    for (final factor in [BigInt.two, BigInt.from(5)]) {
      while (rest % factor == BigInt.zero) {
        rest ~/= factor;
      }
    }
    return rest == BigInt.one;
  }

  @override
  int compareTo(Exact other) => (numerator * other.denominator).compareTo(other.numerator * denominator);

  @override
  bool operator ==(Object other) => other is Exact && other.numerator == numerator && other.denominator == denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);

  @override
  String toString() => isInteger ? '$numerator' : '$numerator/$denominator';
}

import 'exact.dart';

/// The sign before a negative number in what is shown and typed: a minus,
/// not a hyphen, as the keypad's.
const minus = '−';

/// [value] in decimals, as a person reads it: `1,234.5`, `0.333333333333333`.
///
/// A number that ends in decimals is written out whole while it is at most
/// [_exactDigits] significant digits; any other is rounded to
/// [_roundedDigits]. Past what reads plainly it is written with an
/// exponent, `1.5e30`, which a sum can take back in.
///
/// [grouped] puts commas between thousands, for reading; without them it
/// can be typed again. [sign] is what goes before a negative number: a
/// hyphen, for copying to other apps.
String formatNumber(Exact value, {bool grouped = true, String sign = minus}) {
  if (value.isZero) return '0';
  final magnitude = value.abs();
  final exponent = _exponent(magnitude);

  String digits;
  var e = exponent;
  final exact = _exactDigitsOf(magnitude);
  if (exact != null && exact.length <= _exactDigits && e >= _smallest && e < _largest) {
    digits = exact;
  } else {
    // The first _roundedDigits digits, rounded half away from zero.
    final shift = _roundedDigits - 1 - e;
    final scaled = shift >= 0
        ? magnitude * Exact(_ten.pow(shift))
        : magnitude / Exact(_ten.pow(-shift));
    var rounded = (scaled.numerator * BigInt.two + scaled.denominator) ~/ (scaled.denominator * BigInt.two);
    if (rounded >= _ten.pow(_roundedDigits)) {
      rounded ~/= _ten;
      e += 1;
    }
    digits = rounded.toString().replaceFirst(RegExp(r'0+$'), '');
  }

  final String text;
  if (e >= _smallest && e < _largest) {
    text = _plain(digits, e, grouped: grouped);
  } else {
    final rest = digits.substring(1);
    text = '${digits[0]}${rest.isEmpty ? '' : '.$rest'}e$e';
  }
  return value.isNegative ? '$sign$text' : text;
}

const _exactDigits = 24;
const _roundedDigits = 15;

/// The least and the most exponent written without one.
const _smallest = -10;
const _largest = 21;

final _ten = BigInt.from(10);

/// The power of ten of [value]'s first digit: 2 for 123, -2 for 0.012.
int _exponent(Exact value) {
  var e = value.numerator.toString().length - value.denominator.toString().length;
  // Off by at most one from the digit counts alone.
  if (_atLeastTenTo(value, e)) {
    while (_atLeastTenTo(value, e + 1)) {
      e += 1;
    }
  } else {
    while (!_atLeastTenTo(value, e)) {
      e -= 1;
    }
  }
  return e;
}

bool _atLeastTenTo(Exact value, int e) =>
    e >= 0 ? value.numerator >= value.denominator * _ten.pow(e) : value.numerator * _ten.pow(-e) >= value.denominator;

/// [value]'s significant digits, if its decimals end, with no zeros at
/// either end: `15` for 0.015 or 1500.
String? _exactDigitsOf(Exact value) {
  if (!value.terminates) return null;
  var scaled = value;
  while (!scaled.isInteger) {
    scaled = scaled * Exact(_ten);
  }
  return scaled.numerator.toString().replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'^0+'), '');
}

/// [digits], the first in the place of 10^[e], with a point where it goes.
String _plain(String digits, int e, {required bool grouped}) {
  if (e < 0) return '0.${'0' * (-e - 1)}$digits';
  final whole = digits.length > e + 1 ? digits.substring(0, e + 1) : digits.padRight(e + 1, '0');
  final fraction = digits.length > e + 1 ? digits.substring(e + 1) : '';
  final grouping = grouped ? _group(whole) : whole;
  return fraction.isEmpty ? grouping : '$grouping.$fraction';
}

String _group(String whole) {
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
    buffer.write(whole[i]);
  }
  return buffer.toString();
}

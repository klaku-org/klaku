import 'exact.dart';

/// The sign shown before negative numbers: a true minus sign (U+2212), not a
/// hyphen, matching the keypad.
const minus = '−';

/// Formats [value] in decimal for reading, e.g. `1,234.5` or
/// `0.333333333333333`.
///
/// A terminating decimal is written in full if it has at most [_exactDigits]
/// significant digits; anything else is rounded to [_roundedDigits]. Numbers
/// too large or too small to read comfortably use an exponent, e.g. `1.5e30`,
/// which a sum can parse back.
///
/// [grouped] adds thousands separators for display; without them the result can
/// be typed back in. [sign] is the negative sign to use; pass a hyphen when
/// copying to other apps.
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
    final scaled = shift >= 0 ? magnitude * Exact(_ten.pow(shift)) : magnitude / Exact(_ten.pow(-shift));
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

/// The smallest and largest exponents written without exponent notation.
const _smallest = -10;
const _largest = 21;

final _ten = BigInt.from(10);

/// The power of ten of [value]'s leading digit: 2 for 123, -2 for 0.012.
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

/// [value]'s significant digits with leading and trailing zeros removed, if its
/// decimal expansion terminates, e.g. `15` for both 0.015 and 1500. Null
/// otherwise.
String? _exactDigitsOf(Exact value) {
  if (!value.terminates) return null;
  var scaled = value;
  while (!scaled.isInteger) {
    scaled = scaled * Exact(_ten);
  }
  return scaled.numerator.toString().replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'^0+'), '');
}

/// Places a decimal point in [digits], whose first digit is in the 10^[e]
/// place.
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

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_calculator/src/domain/exact.dart';
import 'package:klaku_calculator/src/domain/number_format.dart';

Exact n(String source) => Exact.tryParse(source)!;

void main() {
  group('Exact', () {
    test('reads decimals and exponents', () {
      expect(n('12'), Exact.fromInt(12));
      expect(n('0.5'), Exact(BigInt.one, BigInt.two));
      expect(n('.5'), n('0.5'));
      expect(n('5.'), n('5'));
      expect(n('1.5e3'), n('1500'));
      expect(n('15e-1'), n('1.5'));
    });

    test('reads nothing that is not a number', () {
      for (final source in ['', '.', 'e5', '1.2.3', '1e', '1e99999', '1e99999999999999999999']) {
        expect(Exact.tryParse(source), isNull, reason: source);
      }
    });

    test('adds decimals exactly', () {
      expect(n('0.1') + n('0.2'), n('0.3'));
      expect(n('1') / n('3') * n('3'), Exact.one);
    });

    test('keeps lowest terms, the sign on top', () {
      final half = Exact(BigInt.from(-2), BigInt.from(-4));
      expect(half.numerator, BigInt.one);
      expect(half.denominator, BigInt.two);
      expect(Exact(BigInt.one, BigInt.from(-2)).numerator, BigInt.from(-1));
    });

    test('will not divide by zero', () {
      expect(() => Exact.one / Exact.zero, throwsUnsupportedError);
    });

    test('knows whose decimals end', () {
      expect(n('0.125').terminates, isTrue);
      expect((Exact.one / n('3')).terminates, isFalse);
    });
  });

  group('formatNumber', () {
    String f(Exact value, {bool grouped = true}) => formatNumber(value, grouped: grouped);

    test('writes whole numbers and ended decimals out', () {
      expect(f(Exact.zero), '0');
      expect(f(n('54')), '54');
      expect(f(n('0.3')), '0.3');
      expect(f(n('0.015')), '0.015');
      expect(f(n('1500')), '1,500');
      expect(f(n('123456789.123456789')), '123,456,789.123456789');
    });

    test('groups thousands only when asked', () {
      expect(f(n('1234567.5')), '1,234,567.5');
      expect(f(n('1234567.5'), grouped: false), '1234567.5');
      expect(f(n('100')), '100');
    });

    test('rounds decimals without end to 15 digits', () {
      expect(f(Exact.one / n('3')), '0.333333333333333');
      expect(f(n('2') / n('3')), '0.666666666666667');
      expect(f(n('200') / n('3')), '66.6666666666667');
    });

    test('carries a rounding up into the next place', () {
      expect(f(n('9.9999999999999999') / n('1') + Exact.one / n('3e20')), '10');
    });

    test('writes past what reads plainly with an exponent', () {
      expect(f(n('1e30')), '1e30');
      expect(f(n('1.5e30')), '1.5e30');
      expect(f(n('1e-12')), '1e-12');
      expect(f(n('1e-10')), '0.0000000001');
      expect(f(n('123456789012345678901')), '123,456,789,012,345,678,901');
      expect(f(n('1234567890123456789012')), '1.23456789012346e21');
    });

    test('takes back what it writes', () {
      for (final source in ['1e30', '1.5e-12', '0.333333333333333', '1234567.5']) {
        final written = formatNumber(n(source), grouped: false);
        expect(Exact.tryParse(written), n(source), reason: written);
      }
    });

    test('signs a negative number with a minus, or what is asked', () {
      expect(f(-n('5')), '${minus}5');
      expect(formatNumber(-n('1500'), grouped: false, sign: '-'), '-1500');
    });
  });
}

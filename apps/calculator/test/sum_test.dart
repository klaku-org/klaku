import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_calculator/src/domain/exact.dart';
import 'package:klaku_calculator/src/domain/number_format.dart';
import 'package:klaku_calculator/src/domain/sum.dart';

Value v(String source, {bool worked = true}) {
  final value = Exact.tryParse(source.replaceFirst('-', ''))!;
  return Value(source.startsWith('-') ? -value : value, worked: worked);
}

void main() {
  group('evaluate', () {
    test('works out the four operations by precedence', () {
      expect(evaluate('12 × 4.5'), v('54'));
      expect(evaluate('2 + 3 × 4'), v('14'));
      expect(evaluate('2 $minus 3 $minus 4'), v('-5'));
      expect(evaluate('8 ÷ 4 ÷ 2'), v('1'));
      expect(evaluate('0.1 + 0.2'), v('0.3'));
    });

    test('takes ASCII operators too', () {
      expect(evaluate('6*7'), v('42'));
      expect(evaluate('7-10/2'), v('2'));
      expect(evaluate('3x3'), v('9'));
    });

    test('brackets, and a number before one multiplies', () {
      expect(evaluate('(18 + 2) × 1.2'), v('24'));
      expect(evaluate('2(3 + 4)'), v('14'));
      expect(evaluate('(1 + 1)(2 + 2)'), v('8'));
    });

    test('closes brackets left open at the end', () {
      expect(evaluate('(2 + 3'), v('5'));
      expect(evaluate('2 × (3 + (4'), v('14'));
    });

    test('signs', () {
      expect(evaluate('${minus}5'), v('-5'));
      expect(evaluate('5 × ${minus}2'), v('-10'));
      expect(evaluate('$minus(2 + 3)'), v('-5'));
      expect(evaluate('5 $minus ${minus}2'), v('7'));
    });

    test('a percentage is hundredths, or a share after + and −', () {
      expect(evaluate('50%'), v('0.5'));
      expect(evaluate('200 × 10%'), v('20'));
      expect(evaluate('200 + 10%'), v('220'));
      expect(evaluate('200 $minus 10%'), v('180'));
      expect(evaluate('200 + 10% × 2'), v('200.2'));
    });

    test('reads past commas between thousands', () {
      expect(evaluate('1,000 + 1'), v('1001'));
    });

    test('a number alone is not worked', () {
      expect(evaluate('42'), v('42', worked: false));
      expect(evaluate('1,500'), v('1500', worked: false));
    });

    test('a sum not finished has no answer yet', () {
      for (final source in ['', '  ', '12 +', '12 × (', minus, '(']) {
        expect(evaluate(source), const Incomplete(), reason: source);
      }
    });

    test('says what is wrong with a sum that has no answer', () {
      expect(evaluate('1 ÷ 0'), Invalid.divisionByZero);
      expect(evaluate('1 ÷ (2 $minus 2)'), Invalid.divisionByZero);
      for (final source in ['1 2', '× 2', '2 +× 3', '2)', '()', '.', '1.2.3', 'abc', '2 % 3']) {
        expect(evaluate(source), Invalid.notASum, reason: source);
      }
    });
  });

  group('tidy', () {
    test('spaces operators and leaves signs and brackets close', () {
      expect(tidy('12+3*(-4)'), '12 + 3 × (${minus}4)');
      expect(tidy('200+10%'), '200 + 10%');
      expect(tidy('-5-3'), '${minus}5 $minus 3');
      expect(tidy(' 2 ( 3 ) '), '2(3)');
    });

    test('leaves what is not a sum as it was', () {
      expect(tidy('abc'), 'abc');
    });
  });
}

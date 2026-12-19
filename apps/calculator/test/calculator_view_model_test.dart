import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_calculator/src/domain/exact.dart';
import 'package:klaku_calculator/src/domain/number_format.dart';
import 'package:klaku_calculator/src/domain/sum.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_view_model.dart';

Exact n(String source) => Exact.tryParse(source)!;

void main() {
  late CalculatorViewModel vm;

  setUp(() => vm = CalculatorViewModel());
  tearDown(() => vm.dispose());

  void press(String keys) {
    for (final key in keys.split(' ')) {
      vm.insert(key);
    }
  }

  /// Types [text] into the field the way a keyboard would, through its
  /// formatter.
  void type(String text) {
    final old = vm.input.value;
    final at = old.selection.isValid ? old.selection.end : old.text.length;
    final proposed = TextEditingValue(
      text: old.text.replaceRange(at, at, text),
      selection: TextSelection.collapsed(offset: at + text.length),
    );
    vm.input.value = vm.formatter.formatEditUpdate(old, proposed);
  }

  group('the keypad', () {
    test('puts keys in, and the answer shows as the sum is written', () {
      press('1 2 × 4 . 5');
      expect(vm.input.text, '12×4.5');
      expect(vm.answer, n('54'));
      expect(vm.settled, isFalse);
    });

    test('shows no answer for a number alone', () {
      press('4 2');
      expect(vm.answer, isNull);
    });

    test('an operator after another replaces it', () {
      press('2 × +');
      expect(vm.input.text, '2+');
    });

    test('but a minus after × or ÷ makes the next number negative', () {
      press('2 × $minus 3');
      expect(vm.input.text, '2×${minus}3');
      expect(vm.answer, n('6') * -Exact.one);
    });

    test('brackets open where a number starts and close where one is open', () {
      vm.bracket();
      press('2 +');
      vm.bracket();
      press('3');
      vm.bracket();
      vm.bracket();
      expect(vm.input.text, '(2+(3))');
    });

    test('changes the sign of the number before the cursor', () {
      press('5');
      vm.toggleSign();
      expect(vm.input.text, '${minus}5');
      vm.toggleSign();
      expect(vm.input.text, '5');

      press('$minus 3');
      vm.toggleSign();
      expect(vm.input.text, '5+3');
      vm.toggleSign();
      expect(vm.input.text, '5${minus}3');

      press('× 2');
      vm.toggleSign();
      expect(vm.input.text, '5${minus}3×${minus}2');
    });

    test('changes the sign with nothing written', () {
      vm.toggleSign();
      expect(vm.input.text, minus);
    });

    test('backspace takes back a character', () {
      press('1 2');
      vm.backspace();
      expect(vm.input.text, '1');
      vm.backspace();
      vm.backspace();
      expect(vm.input.text, '');
    });
  });

  group('typing', () {
    test('keeps to a sum, in its own signs', () {
      type('6*7-1/2 abc');
      expect(vm.input.text, '6×7${minus}1÷2 ');
    });
  });

  group('equals', () {
    test('puts the sum on the tape and leaves its answer up', () {
      press('1 2 + 3');
      vm.equals();
      expect(vm.tape.single.sum, '12 + 3');
      expect(vm.tape.single.value, n('15'));
      expect(vm.input.text, '');
      expect(vm.answer, n('15'));
      expect(vm.settled, isTrue);
    });

    test('an operator next goes on from the answer', () {
      press('1 2 + 3');
      vm.equals();
      type('×2');
      expect(vm.input.text, '15×2');
      expect(vm.answer, n('30'));
    });

    test('the keypad goes on from the answer too', () {
      press('2 + 2');
      vm.equals();
      press('×');
      expect(vm.input.text, '4×');
    });

    test('a number next starts a new sum, and the old answer goes', () {
      press('2 + 2');
      vm.equals();
      press('7');
      expect(vm.input.text, '7');
      vm.backspace();
      expect(vm.answer, isNull);
      expect(vm.settled, isFalse);
    });

    test('a number alone is the answer but not kept on the tape', () {
      press('4 2');
      vm.equals();
      expect(vm.tape, isEmpty);
      expect(vm.answer, n('42'));
    });

    test('says why a sum has no answer, until it is changed', () {
      press('1 ÷ 0');
      vm.equals();
      expect(vm.error, Invalid.divisionByZero);
      expect(vm.input.text, '1÷0');
      expect(vm.tape, isEmpty);
      vm.backspace();
      expect(vm.error, isNull);

      press('+');
      vm.equals();
      expect(vm.error, CalculatorViewModel.unfinished);
    });

    test('does nothing with nothing written', () {
      vm.equals();
      expect(vm.tape, isEmpty);
      expect(vm.error, isNull);
    });
  });

  group('clear', () {
    test('clears the sum, then the answer', () {
      press('2 + 2');
      vm.equals();
      press('3');
      vm.clear();
      expect(vm.input.text, '');
      vm.clear();
      expect(vm.answer, isNull);
    });
  });

  group('the tape', () {
    test('a sum on it puts its answer in at the cursor', () {
      press('1 ÷ 4');
      vm.equals();
      press('1 +');
      vm.reuse(vm.tape.single);
      expect(vm.input.text, '1+0.25');
    });

    test('is cleared', () {
      press('1 + 1');
      vm.equals();
      vm.clearTape();
      expect(vm.tape, isEmpty);
    });
  });

  test('copies the answer plainly, for other apps', () {
    press('0 $minus 1 2 3 4');
    expect(vm.copyText, '-1234');
    vm.clear();
    expect(vm.copyText, isNull);
  });
}

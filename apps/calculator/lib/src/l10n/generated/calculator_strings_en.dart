// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'calculator_strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class CalculatorStringsEn extends CalculatorStrings {
  CalculatorStringsEn([String locale = 'en']) : super(locale);

  @override
  String get copyAnswer => 'Copy answer';

  @override
  String get clearTape => 'Clear tape';

  @override
  String get sum => 'Sum';

  @override
  String tapeEntry(String sum, String answer) {
    return '$sum = $answer';
  }

  @override
  String get keyClear => 'Clear';

  @override
  String get keyBackspace => 'Backspace';

  @override
  String get keyBracket => 'Bracket';

  @override
  String get keyPercent => 'Percent';

  @override
  String get keyDivide => 'Divide';

  @override
  String get keyTimes => 'Times';

  @override
  String get keyMinus => 'Minus';

  @override
  String get keyPlus => 'Plus';

  @override
  String get keyChangeSign => 'Change sign';

  @override
  String get keyPoint => 'Point';

  @override
  String get keyEquals => 'Equals';

  @override
  String invalid(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'notASum': 'Not a sum',
      'divisionByZero': 'Can\'t divide by zero',
      'other': 'Not finished',
    });
    return '$_temp0';
  }

  @override
  String get tape => 'tape';
}

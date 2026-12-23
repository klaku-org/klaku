// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'calculator_strings.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class CalculatorStringsDe extends CalculatorStrings {
  CalculatorStringsDe([String locale = 'de']) : super(locale);

  @override
  String get copyAnswer => 'Ergebnis kopieren';

  @override
  String get clearTape => 'Streifen leeren';

  @override
  String get sum => 'Rechnung';

  @override
  String tapeEntry(String sum, String answer) {
    return '$sum = $answer';
  }

  @override
  String get keyClear => 'Löschen';

  @override
  String get keyBackspace => 'Rücktaste';

  @override
  String get keyBracket => 'Klammer';

  @override
  String get keyPercent => 'Prozent';

  @override
  String get keyDivide => 'Geteilt durch';

  @override
  String get keyTimes => 'Mal';

  @override
  String get keyMinus => 'Minus';

  @override
  String get keyPlus => 'Plus';

  @override
  String get keyChangeSign => 'Vorzeichen wechseln';

  @override
  String get keyPoint => 'Dezimalpunkt';

  @override
  String get keyEquals => 'Gleich';

  @override
  String invalid(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'notASum': 'Keine Rechnung',
      'divisionByZero': 'Durch null kann man nicht teilen',
      'other': 'Nicht fertig',
    });
    return '$_temp0';
  }

  @override
  String get tape => 'Streifen';
}

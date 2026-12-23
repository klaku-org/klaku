// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'keyboard_strings.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class KeyboardStringsDe extends KeyboardStrings {
  KeyboardStringsDe([String locale = 'de']) : super(locale);

  @override
  String get keyboard => 'Tastatur';

  @override
  String get typeHere => 'Hier tippen';

  @override
  String get yourWords => 'Deine Wörter';

  @override
  String get addWord => 'Wort hinzufügen';

  @override
  String get add => 'Hinzufügen';

  @override
  String get noWords => 'noch keine Wörter';

  @override
  String get noWordsMessage =>
      'Tippst du ein Wort, das die Tastatur nicht kennt, zeigt sie es in Anführungszeichen über den Tasten. Tippe darauf, um es zu behalten, dann landet es hier.';

  @override
  String deleteWord(String word) {
    return '$word löschen';
  }

  @override
  String get words => 'Wörter';

  @override
  String get forget => 'vergessen';

  @override
  String get tryIt => 'Ausprobieren';

  @override
  String get yourWordsRow => 'Deine Wörter';

  @override
  String get keptOnPhone => 'Auf diesem Telefon gespeichert';

  @override
  String get correctTypos => 'Tippfehler korrigieren';

  @override
  String get undoHint => 'Die Rücktaste gleich danach macht es rückgängig';

  @override
  String get typingWith => 'Tippen mit';

  @override
  String get appName => 'Klaku Keyboard';

  @override
  String get noInternet => 'Kein Internetzugang. Was du tippst, bleibt auf diesem Telefon.';

  @override
  String get turnItOn => 'einschalten';

  @override
  String get turnOnBody => 'Android warnt, dass eine Tastatur sieht, was du tippst. Diese hat keinen Internetzugang.';

  @override
  String get turnOn => 'Einschalten';

  @override
  String get chooseIt => 'auswählen';

  @override
  String get chooseBody => 'Wähle sie dann als die Tastatur, mit der du tippst.';

  @override
  String get choose => 'Auswählen';

  @override
  String get turnOnFirst => 'Schalte sie zuerst ein';

  @override
  String get shift => 'Umschalt';

  @override
  String get backspace => 'Rücktaste';

  @override
  String page(String page) {
    String _temp0 = intl.Intl.selectLogic(page, {
      'letters': 'Buchstaben',
      'symbols': 'Ziffern und Symbole',
      'more': 'Weitere Symbole',
      'other': 'Emoji',
    });
    return '$_temp0';
  }

  @override
  String get space => 'Leertaste';

  @override
  String get spaceKey => 'Leerzeichen';

  @override
  String enter(String action) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'newline': 'Neue Zeile',
      'go': 'Los',
      'search': 'Suchen',
      'send': 'Senden',
      'next': 'Weiter',
      'previous': 'Zurück',
      'done': 'Fertig',
      'other': 'Eingabe',
    });
    return '$_temp0';
  }

  @override
  String forgetQuestion(String word) {
    return '„$word“ vergessen?';
  }

  @override
  String keepWord(String word) {
    return '„$word“ behalten';
  }
}

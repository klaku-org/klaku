// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'keyboard_strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class KeyboardStringsEn extends KeyboardStrings {
  KeyboardStringsEn([String locale = 'en']) : super(locale);

  @override
  String get keyboard => 'keyboard';

  @override
  String get typeHere => 'Type here';

  @override
  String get yourWords => 'your words';

  @override
  String get addWord => 'Add a word';

  @override
  String get add => 'Add';

  @override
  String get noWords => 'no words yet';

  @override
  String get noWordsMessage =>
      'When you type a word the keyboard doesn’t know, it shows it in quotes above the keys. Tap it to keep it, and it lands here.';

  @override
  String deleteWord(String word) {
    return 'Delete $word';
  }

  @override
  String get words => 'words';

  @override
  String get forget => 'forget';

  @override
  String get tryIt => 'Try it';

  @override
  String get yourWordsRow => 'Your words';

  @override
  String get keptOnPhone => 'Kept on this phone';

  @override
  String get correctTypos => 'Correct typos';

  @override
  String get undoHint => 'Backspace straight after undoes it';

  @override
  String get typingWith => 'Typing with';

  @override
  String get appName => 'Klaku Keyboard';

  @override
  String get noInternet => 'No internet access. What you type stays on this phone.';

  @override
  String get turnItOn => 'turn it on';

  @override
  String get turnOnBody => 'Android will warn that a keyboard can see what you type. This one has no internet access.';

  @override
  String get turnOn => 'Turn on';

  @override
  String get chooseIt => 'choose it';

  @override
  String get chooseBody => 'Then pick it as the keyboard you type with.';

  @override
  String get choose => 'Choose';

  @override
  String get turnOnFirst => 'Turn it on first';

  @override
  String get shift => 'Shift';

  @override
  String get backspace => 'Backspace';

  @override
  String page(String page) {
    String _temp0 = intl.Intl.selectLogic(page, {
      'letters': 'Letters',
      'symbols': 'Digits and symbols',
      'more': 'More symbols',
      'other': 'Emoji',
    });
    return '$_temp0';
  }

  @override
  String get space => 'Space';

  @override
  String get spaceKey => 'space';

  @override
  String enter(String action) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'newline': 'New line',
      'go': 'Go',
      'search': 'Search',
      'send': 'Send',
      'next': 'Next',
      'previous': 'Previous',
      'done': 'Done',
      'other': 'Enter',
    });
    return '$_temp0';
  }

  @override
  String forgetQuestion(String word) {
    return 'Forget “$word”?';
  }

  @override
  String keepWord(String word) {
    return 'keep “$word”';
  }
}

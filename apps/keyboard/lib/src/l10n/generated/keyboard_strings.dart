import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'keyboard_strings_de.dart';
import 'keyboard_strings_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of KeyboardStrings
/// returned by `KeyboardStrings.of(context)`.
///
/// Applications need to include `KeyboardStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/keyboard_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: KeyboardStrings.localizationsDelegates,
///   supportedLocales: KeyboardStrings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the KeyboardStrings.supportedLocales
/// property.
abstract class KeyboardStrings {
  KeyboardStrings(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static KeyboardStrings? of(BuildContext context) {
    return Localizations.of<KeyboardStrings>(context, KeyboardStrings);
  }

  static const LocalizationsDelegate<KeyboardStrings> delegate = _KeyboardStringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('de')];

  /// The app's title. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'keyboard'**
  String get keyboard;

  /// Placeholder of a field to try the keyboard in.
  ///
  /// In en, this message translates to:
  /// **'Type here'**
  String get typeHere;

  /// The learned words' title. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'your words'**
  String get yourWords;

  /// Placeholder and label of the field that adds a word.
  ///
  /// In en, this message translates to:
  /// **'Add a word'**
  String get addWord;

  /// Button, and command, that adds a word.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// Title when no word is learned. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'no words yet'**
  String get noWords;

  /// How words are learned, when none is.
  ///
  /// In en, this message translates to:
  /// **'When you type a word the keyboard doesn’t know, it shows it in quotes above the keys. Tap it to keep it, and it lands here.'**
  String get noWordsMessage;

  /// Tooltip of a learned word's delete button.
  ///
  /// In en, this message translates to:
  /// **'Delete {word}'**
  String deleteWord(String word);

  /// The command that lists the learned words. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'words'**
  String get words;

  /// The command, and the confirming button, that forgets a learned word. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'forget'**
  String get forget;

  /// Label of a field to try the keyboard in.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get tryIt;

  /// The settings row that opens the learned words.
  ///
  /// In en, this message translates to:
  /// **'Your words'**
  String get yourWordsRow;

  /// Under the learned words' row.
  ///
  /// In en, this message translates to:
  /// **'Kept on this phone'**
  String get keptOnPhone;

  /// The autocorrect setting.
  ///
  /// In en, this message translates to:
  /// **'Correct typos'**
  String get correctTypos;

  /// Under the autocorrect setting.
  ///
  /// In en, this message translates to:
  /// **'Backspace straight after undoes it'**
  String get undoHint;

  /// The row that chooses the keyboard in use.
  ///
  /// In en, this message translates to:
  /// **'Typing with'**
  String get typingWith;

  /// The keyboard's name.
  ///
  /// In en, this message translates to:
  /// **'Klaku Keyboard'**
  String get appName;

  /// The keyboard's promise, under the settings.
  ///
  /// In en, this message translates to:
  /// **'No internet access. What you type stays on this phone.'**
  String get noInternet;

  /// A setup step's title. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'turn it on'**
  String get turnItOn;

  /// What turning the keyboard on means.
  ///
  /// In en, this message translates to:
  /// **'Android will warn that a keyboard can see what you type. This one has no internet access.'**
  String get turnOnBody;

  /// Button that opens Android's keyboard settings.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// A setup step's title. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'choose it'**
  String get chooseIt;

  /// What choosing the keyboard means.
  ///
  /// In en, this message translates to:
  /// **'Then pick it as the keyboard you type with.'**
  String get chooseBody;

  /// Button that opens Android's keyboard picker.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get choose;

  /// Why choosing is not possible yet.
  ///
  /// In en, this message translates to:
  /// **'Turn it on first'**
  String get turnOnFirst;

  /// Screen reader label of a key.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get shift;

  /// Screen reader label of a key.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get backspace;

  /// Screen reader label of the key that turns to a page of keys, by its name.
  ///
  /// In en, this message translates to:
  /// **'{page, select, letters{Letters} symbols{Digits and symbols} more{More symbols} other{Emoji}}'**
  String page(String page);

  /// Screen reader label of the space key.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get space;

  /// What the space key shows. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'space'**
  String get spaceKey;

  /// Screen reader label of the enter key, by what it does in the field.
  ///
  /// In en, this message translates to:
  /// **'{action, select, newline{New line} go{Go} search{Search} send{Send} next{Next} previous{Previous} done{Done} other{Enter}}'**
  String enter(String action);

  /// Asks before forgetting a suggested word.
  ///
  /// In en, this message translates to:
  /// **'Forget “{word}”?'**
  String forgetQuestion(String word);

  /// Screen reader label of the suggestion that keeps the word typed, which the keyboard does not know.
  ///
  /// In en, this message translates to:
  /// **'keep “{word}”'**
  String keepWord(String word);
}

class _KeyboardStringsDelegate extends LocalizationsDelegate<KeyboardStrings> {
  const _KeyboardStringsDelegate();

  @override
  Future<KeyboardStrings> load(Locale locale) {
    return SynchronousFuture<KeyboardStrings>(lookupKeyboardStrings(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_KeyboardStringsDelegate old) => false;
}

KeyboardStrings lookupKeyboardStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return KeyboardStringsDe();
    case 'en':
      return KeyboardStringsEn();
  }

  throw FlutterError(
    'KeyboardStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

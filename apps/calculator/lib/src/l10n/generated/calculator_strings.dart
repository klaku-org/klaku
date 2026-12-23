import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'calculator_strings_de.dart';
import 'calculator_strings_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of CalculatorStrings
/// returned by `CalculatorStrings.of(context)`.
///
/// Applications need to include `CalculatorStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/calculator_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: CalculatorStrings.localizationsDelegates,
///   supportedLocales: CalculatorStrings.supportedLocales,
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
/// be consistent with the languages listed in the CalculatorStrings.supportedLocales
/// property.
abstract class CalculatorStrings {
  CalculatorStrings(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static CalculatorStrings? of(BuildContext context) {
    return Localizations.of<CalculatorStrings>(context, CalculatorStrings);
  }

  static const LocalizationsDelegate<CalculatorStrings> delegate = _CalculatorStringsDelegate();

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

  /// Tooltip of the button that copies the result shown.
  ///
  /// In en, this message translates to:
  /// **'Copy answer'**
  String get copyAnswer;

  /// The command, and its button's tooltip, that clears every sum worked out so far.
  ///
  /// In en, this message translates to:
  /// **'Clear tape'**
  String get clearTape;

  /// Screen reader label of the field the sum is typed into.
  ///
  /// In en, this message translates to:
  /// **'Sum'**
  String get sum;

  /// Screen reader label of a sum on the tape, with its result.
  ///
  /// In en, this message translates to:
  /// **'{sum} = {answer}'**
  String tapeEntry(String sum, String answer);

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get keyClear;

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get keyBackspace;

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Bracket'**
  String get keyBracket;

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get keyPercent;

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Divide'**
  String get keyDivide;

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get keyTimes;

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Minus'**
  String get keyMinus;

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Plus'**
  String get keyPlus;

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Change sign'**
  String get keyChangeSign;

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Point'**
  String get keyPoint;

  /// Screen reader label of a key on the keypad.
  ///
  /// In en, this message translates to:
  /// **'Equals'**
  String get keyEquals;

  /// Why a sum has no result, by its reason's name.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, notASum{Not a sum} divisionByZero{Can\'t divide by zero} other{Not finished}}'**
  String invalid(String reason);

  /// The command that reads the tape, as a person sees it named. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'tape'**
  String get tape;
}

class _CalculatorStringsDelegate extends LocalizationsDelegate<CalculatorStrings> {
  const _CalculatorStringsDelegate();

  @override
  Future<CalculatorStrings> load(Locale locale) {
    return SynchronousFuture<CalculatorStrings>(lookupCalculatorStrings(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_CalculatorStringsDelegate old) => false;
}

CalculatorStrings lookupCalculatorStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return CalculatorStringsDe();
    case 'en':
      return CalculatorStringsEn();
  }

  throw FlutterError(
    'CalculatorStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

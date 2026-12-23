import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'klaku_strings_de.dart';
import 'klaku_strings_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of KlakuStrings
/// returned by `KlakuStrings.of(context)`.
///
/// Applications need to include `KlakuStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/klaku_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: KlakuStrings.localizationsDelegates,
///   supportedLocales: KlakuStrings.supportedLocales,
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
/// be consistent with the languages listed in the KlakuStrings.supportedLocales
/// property.
abstract class KlakuStrings {
  KlakuStrings(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static KlakuStrings? of(BuildContext context) {
    return Localizations.of<KlakuStrings>(context, KlakuStrings);
  }

  static const LocalizationsDelegate<KlakuStrings> delegate = _KlakuStringsDelegate();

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

  /// Screen reader value for a button whose action is in progress.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get working;

  /// The menu that overflowing commands fold into. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'more'**
  String get more;

  /// Close a window, dialog or panel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Go back to the screen this one was opened from.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Screen reader label for the area behind a dialog, which dismisses it.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// A dialog's cancel button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// What a confirmation says when an agent, not the person, asks for something that destroys.
  ///
  /// In en, this message translates to:
  /// **'An agent asks to do this.'**
  String get agentAsks;

  /// The cancel option of an inline confirmation. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'keep'**
  String get keep;

  /// Clear a field.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// A search field's placeholder. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'search'**
  String get search;

  /// Screen reader label for a completed step.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// Screen reader label for the divider between two panes.
  ///
  /// In en, this message translates to:
  /// **'Divider'**
  String get divider;

  /// No description provided for @minimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get minimize;

  /// No description provided for @maximize.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get maximize;

  /// No description provided for @cut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get cut;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get paste;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @lookUp.
  ///
  /// In en, this message translates to:
  /// **'Look up'**
  String get lookUp;

  /// No description provided for @searchWeb.
  ///
  /// In en, this message translates to:
  /// **'Search the web'**
  String get searchWeb;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @scanText.
  ///
  /// In en, this message translates to:
  /// **'Scan text'**
  String get scanText;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get moveDown;

  /// No description provided for @moveLeft.
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get moveLeft;

  /// No description provided for @moveRight.
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get moveRight;

  /// No description provided for @doneArranging.
  ///
  /// In en, this message translates to:
  /// **'Done arranging'**
  String get doneArranging;

  /// No description provided for @unpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get unpin;

  /// Screen reader label for a trail of the places above a screen.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get path;

  /// Screen reader label for the ellipsis button that a long trail collapses its middle steps into.
  ///
  /// In en, this message translates to:
  /// **'Places in between'**
  String get placesBetween;

  /// Screen reader label for the emoji picker a text field opens with Ctrl+.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get emoji;

  /// Labels for the buttons that hide and show a window's sidebar.
  ///
  /// In en, this message translates to:
  /// **'Hide the sidebar'**
  String get hideSidebar;

  /// No description provided for @showSidebar.
  ///
  /// In en, this message translates to:
  /// **'Show the sidebar'**
  String get showSidebar;

  /// The action offered when long-pressing an empty spot on a board.
  ///
  /// In en, this message translates to:
  /// **'Add here'**
  String get addHere;

  /// Exit multi-selection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get clearSelection;

  /// Screen reader announcement when multi-selection ends.
  ///
  /// In en, this message translates to:
  /// **'Selection cleared'**
  String get selectionCleared;

  /// Screen reader label for the loading dots shown while something is fetched or read.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// Screen reader labels for a column's sort direction.
  ///
  /// In en, this message translates to:
  /// **'ascending'**
  String get ascending;

  /// No description provided for @descending.
  ///
  /// In en, this message translates to:
  /// **'descending'**
  String get descending;

  /// Key names as printed on keyboards in this language, for formatting shortcuts ([shortcut]).
  ///
  /// In en, this message translates to:
  /// **'Ctrl'**
  String get keyControl;

  /// No description provided for @keyShift.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get keyShift;

  /// No description provided for @keyAlt.
  ///
  /// In en, this message translates to:
  /// **'Alt'**
  String get keyAlt;

  /// No description provided for @keySuper.
  ///
  /// In en, this message translates to:
  /// **'Super'**
  String get keySuper;

  /// No description provided for @keyEscape.
  ///
  /// In en, this message translates to:
  /// **'Esc'**
  String get keyEscape;

  /// No description provided for @keyDelete.
  ///
  /// In en, this message translates to:
  /// **'Del'**
  String get keyDelete;

  /// No description provided for @keyBackspace.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get keyBackspace;

  /// No description provided for @keySpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get keySpace;

  /// No description provided for @keyTab.
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get keyTab;

  /// No description provided for @keyHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get keyHome;

  /// No description provided for @keyEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get keyEnd;

  /// No description provided for @keyPageUp.
  ///
  /// In en, this message translates to:
  /// **'PgUp'**
  String get keyPageUp;

  /// No description provided for @keyPageDown.
  ///
  /// In en, this message translates to:
  /// **'PgDn'**
  String get keyPageDown;

  /// No description provided for @keyInsert.
  ///
  /// In en, this message translates to:
  /// **'Ins'**
  String get keyInsert;

  /// Screen reader label for a tile with new items, e.g. Messages, 2 new.
  ///
  /// In en, this message translates to:
  /// **'{label}, {count} new'**
  String withNew(String label, int count);

  /// Less than a minute ago, or in the future because of clock skew.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// The previous calendar day.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// A time this many minutes ago. German puts the unit in the dative, after "vor".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{count} minutes ago}}'**
  String minutesAgo(int count);

  /// A time this many hours ago. German puts the unit in the dative, after "vor".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String hoursAgo(int count);

  /// A time this many days ago. German puts the unit in the dative, after "vor".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String daysAgo(int count);

  /// A time this many weeks ago. German puts the unit in the dative, after "vor".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week ago} other{{count} weeks ago}}'**
  String weeksAgo(int count);

  /// A time this many months ago. German puts the unit in the dative, after "vor".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month ago} other{{count} months ago}}'**
  String monthsAgo(int count);

  /// A time this many years ago. German puts the unit in the dative, after "vor".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year ago} other{{count} years ago}}'**
  String yearsAgo(int count);

  /// A weekday, by its English name. Lowercase in English; a noun, capitalized, in German.
  ///
  /// In en, this message translates to:
  /// **'{weekday, select, monday{monday} tuesday{tuesday} wednesday{wednesday} thursday{thursday} friday{friday} saturday{saturday} sunday{sunday} other{}}'**
  String weekday(String weekday);

  /// A month, by its English name. Lowercase in English; a noun, capitalized, in German.
  ///
  /// In en, this message translates to:
  /// **'{month, select, january{january} february{february} march{march} april{april} may{may} june{june} july{july} august{august} september{september} october{october} november{november} december{december} other{}}'**
  String month(String month);

  /// A date as a home screen shows it under the time, e.g. monday 14 december, from the weekday and month as named by their own messages.
  ///
  /// In en, this message translates to:
  /// **'{weekday} {day} {month}'**
  String day(String weekday, int day, String month);

  /// Screen reader label for a trail step's chevron button, which opens a menu of the place's contents.
  ///
  /// In en, this message translates to:
  /// **'What is in {place}'**
  String contentsOf(String place);

  /// The number of items selected for a bulk action, e.g. 3 selected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedCount(int count);

  /// Screen reader label for a column header, describing what pressing it does.
  ///
  /// In en, this message translates to:
  /// **'Sort by {column}'**
  String sortBy(String column);

  /// Screen reader label for a column header's resize handle.
  ///
  /// In en, this message translates to:
  /// **'Width of {column}'**
  String widthOf(String column);
}

class _KlakuStringsDelegate extends LocalizationsDelegate<KlakuStrings> {
  const _KlakuStringsDelegate();

  @override
  Future<KlakuStrings> load(Locale locale) {
    return SynchronousFuture<KlakuStrings>(lookupKlakuStrings(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_KlakuStringsDelegate old) => false;
}

KlakuStrings lookupKlakuStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return KlakuStringsDe();
    case 'en':
      return KlakuStringsEn();
  }

  throw FlutterError(
    'KlakuStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

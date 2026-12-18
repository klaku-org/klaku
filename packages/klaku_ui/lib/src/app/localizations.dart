import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// How long ago something was, counted, before it is put into words: what
/// [KLocalizations.ago] words in each language.
sealed class KAgo {
  const KAgo();
}

/// Under a minute, or a time ahead from a clock out of step.
class KJustNow extends KAgo {
  const KJustNow();
}

/// The day before today, by the calendar.
class KYesterday extends KAgo {
  const KYesterday();
}

/// [count] of [unit] ago.
class KAgoCount extends KAgo {
  const KAgoCount(this.count, this.unit);

  final int count;
  final KAgoUnit unit;
}

enum KAgoUnit { minute, hour, day, week, month, year }

/// Every word the design system shows or a screen reader hears, in the
/// language of the app: English, and German. A word chrome sets in lower
/// case is lower case in English and as German writes it in German, where
/// nouns are capitalised: lower case is chosen for each word in each
/// language, never made by `toLowerCase`.
///
/// [KApp] gives every app these, and Flutter's own words, in both; an app's
/// own words are its own.
@immutable
abstract class KLocalizations {
  const KLocalizations();

  /// The languages there are words for.
  static const supportedLocales = [Locale('en'), Locale('de')];

  static const LocalizationsDelegate<KLocalizations> delegate = _KLocalizationsDelegate();

  /// The words for the app [context] is in; English where there are none,
  /// as in a test with no app.
  static KLocalizations of(BuildContext context) => Localizations.of<KLocalizations>(context, KLocalizations) ?? const KLocalizationsEn();

  /// A button whose action is under way, as a screen reader hears it.
  String get working;

  /// The menu a row of commands folds into where they do not all fit:
  /// lower case in English.
  String get more;

  /// Close a window, a dialog, a panel.
  String get close;

  /// Back to the screen this one was opened from.
  String get back;

  /// What pressing behind a dialog does: a screen reader's name for it.
  String get dismiss;

  /// The way out of a question: a dialog's.
  String get cancel;

  /// The way out of a question asked in place: lower case in English.
  String get keep;

  /// Empty a field.
  String get clear;

  /// A search field's placeholder: lower case in English.
  String get search;

  /// A step done, as a screen reader hears it.
  String get done;

  /// The rule between two panes, as a screen reader hears it.
  String get divider;

  String get minimize;
  String get maximize;

  String get cut;
  String get copy;
  String get paste;
  String get selectAll;
  String get delete;
  String get lookUp;
  String get searchWeb;
  String get share;
  String get scanText;

  String get moveUp;
  String get moveDown;
  String get moveLeft;
  String get moveRight;
  String get doneArranging;
  String get unpin;

  /// What a trail of the places above a screen is called: a screen
  /// reader's name for it.
  String get path;

  /// The menu of what is in a place, opened from its step in a trail: a
  /// screen reader's name for its button.
  String contentsOf(String place);

  /// The button a trail too long for its line keeps the places between
  /// its ends behind: a screen reader's name for it.
  String get placesBetween;

  /// The panel of emoji a field opens on Ctrl+.: a screen reader's name
  /// for it.
  String get emoji;

  /// The button that folds a window's sidebar away, and the one that
  /// brings it back.
  String get hideSidebar;
  String get showSidebar;

  /// What holding an empty spot on a board offers.
  String get addHere;

  /// How many things are chosen to act on together: `3 selected`.
  String selectedCount(int count);

  /// Leave choosing things to act on.
  String get clearSelection;

  /// What a screen reader hears as choosing ends.
  String get selectionCleared;

  /// Something not yet there, being fetched or read: a screen reader's
  /// name for the dots running meanwhile.
  String get loading;

  /// A column's header, as a screen reader hears what pressing it does.
  String sortBy(String column);

  /// Which way a column is sorted, as a screen reader hears it.
  String get ascending;
  String get descending;

  /// The edge of a column's header that is dragged to make it wider.
  String widthOf(String column);

  /// The names of keys, as this language prints them on a keyboard: for a
  /// shortcut's label ([shortcut]).
  String get keyControl;
  String get keyShift;
  String get keyAlt;
  String get keySuper;
  String get keyEscape;
  String get keyDelete;
  String get keyBackspace;
  String get keySpace;
  String get keyTab;
  String get keyHome;
  String get keyEnd;
  String get keyPageUp;
  String get keyPageDown;
  String get keyInsert;

  /// A shortcut as it is shown beside what it does: `Ctrl+Shift+N`, and
  /// `Strg+Umschalt+N` in German; on a Mac `⌃ ⇧ N`, its modifiers'
  /// symbols. After Material's menu shortcut labels.
  String shortcut(SingleActivator activator, {TargetPlatform? platform}) {
    final mac = switch (platform ?? defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.iOS => true,
      _ => false,
    };
    final key = activator.trigger;
    final named = switch (key) {
      LogicalKeyboardKey.arrowLeft => '←',
      LogicalKeyboardKey.arrowRight => '→',
      LogicalKeyboardKey.arrowUp => '↑',
      LogicalKeyboardKey.arrowDown => '↓',
      LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter => '↵',
      LogicalKeyboardKey.escape => keyEscape,
      LogicalKeyboardKey.delete => keyDelete,
      LogicalKeyboardKey.backspace => keyBackspace,
      LogicalKeyboardKey.space => keySpace,
      LogicalKeyboardKey.tab => keyTab,
      LogicalKeyboardKey.home => keyHome,
      LogicalKeyboardKey.end => keyEnd,
      LogicalKeyboardKey.pageUp => keyPageUp,
      LogicalKeyboardKey.pageDown => keyPageDown,
      LogicalKeyboardKey.insert => keyInsert,
      // A key that types a character is named by it.
      _ when key.keyId & LogicalKeyboardKey.planeMask == 0 => String.fromCharCode(key.keyId & LogicalKeyboardKey.valueMask).toUpperCase(),
      _ => key.keyLabel,
    };
    if (mac) {
      return [
        if (activator.control) '⌃',
        if (activator.alt) '⌥',
        if (activator.shift) '⇧',
        if (activator.meta) '⌘',
        named,
      ].join(' ');
    }
    return [
      if (activator.control) keyControl,
      if (activator.alt) keyAlt,
      if (activator.shift) keyShift,
      if (activator.meta) keySuper,
      named,
    ].join('+');
  }

  /// A tile with [count] new things: `Messages, 2 new`.
  String withNew(String label, int count);

  /// [ago] in words: `5 minutes ago`.
  String ago(KAgo ago);

  /// A day as a home screen shows it under the time, its weekday and
  /// date: `monday 14 december`, lower case in English.
  String day(DateTime day);
}

/// English.
class KLocalizationsEn extends KLocalizations {
  const KLocalizationsEn();

  @override
  String get working => 'Working';
  @override
  String get more => 'more';
  @override
  String get close => 'Close';
  @override
  String get back => 'Back';
  @override
  String get dismiss => 'Dismiss';
  @override
  String get cancel => 'Cancel';
  @override
  String get keep => 'keep';
  @override
  String get clear => 'Clear';
  @override
  String get search => 'search';
  @override
  String get done => 'Done';
  @override
  String get divider => 'Divider';
  @override
  String get minimize => 'Minimize';
  @override
  String get maximize => 'Maximize';
  @override
  String get cut => 'Cut';
  @override
  String get copy => 'Copy';
  @override
  String get paste => 'Paste';
  @override
  String get selectAll => 'Select all';
  @override
  String get delete => 'Delete';
  @override
  String get lookUp => 'Look up';
  @override
  String get searchWeb => 'Search the web';
  @override
  String get share => 'Share';
  @override
  String get scanText => 'Scan text';
  @override
  String get moveUp => 'Move up';
  @override
  String get moveDown => 'Move down';
  @override
  String get moveLeft => 'Move left';
  @override
  String get moveRight => 'Move right';
  @override
  String get doneArranging => 'Done arranging';
  @override
  String get unpin => 'Unpin';
  @override
  String get path => 'Path';
  @override
  String contentsOf(String place) => 'What is in $place';
  @override
  String get placesBetween => 'Places in between';
  @override
  String get emoji => 'Emoji';
  @override
  String get hideSidebar => 'Hide the sidebar';
  @override
  String get showSidebar => 'Show the sidebar';
  @override
  String get addHere => 'Add here';
  @override
  String selectedCount(int count) => '$count selected';
  @override
  String get clearSelection => 'Clear selection';
  @override
  String get selectionCleared => 'Selection cleared';
  @override
  String get loading => 'Loading';
  @override
  String sortBy(String column) => 'Sort by $column';
  @override
  String get ascending => 'ascending';
  @override
  String get descending => 'descending';
  @override
  String widthOf(String column) => 'Width of $column';

  @override
  String get keyControl => 'Ctrl';
  @override
  String get keyShift => 'Shift';
  @override
  String get keyAlt => 'Alt';
  @override
  String get keySuper => 'Super';
  @override
  String get keyEscape => 'Esc';
  @override
  String get keyDelete => 'Del';
  @override
  String get keyBackspace => 'Backspace';
  @override
  String get keySpace => 'Space';
  @override
  String get keyTab => 'Tab';
  @override
  String get keyHome => 'Home';
  @override
  String get keyEnd => 'End';
  @override
  String get keyPageUp => 'PgUp';
  @override
  String get keyPageDown => 'PgDn';
  @override
  String get keyInsert => 'Ins';

  @override
  String withNew(String label, int count) => '$label, $count new';

  @override
  String ago(KAgo ago) => switch (ago) {
        KJustNow() => 'Just now',
        KYesterday() => 'Yesterday',
        KAgoCount(:final count, :final unit) => count == 1 ? '1 ${unit.name} ago' : '$count ${unit.name}s ago',
      };

  @override
  String day(DateTime day) => '${_weekdays[day.weekday - 1]} ${day.day} ${_months[day.month - 1]}';

  static const _weekdays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
  static const _months = [
    'january', 'february', 'march', 'april', 'may', 'june', //
    'july', 'august', 'september', 'october', 'november', 'december',
  ];
}

/// German.
class KLocalizationsDe extends KLocalizations {
  const KLocalizationsDe();

  @override
  String get working => 'In Arbeit';
  @override
  String get more => 'mehr';
  @override
  String get close => 'Schließen';
  @override
  String get back => 'Zurück';
  @override
  String get dismiss => 'Schließen';
  @override
  String get cancel => 'Abbrechen';
  @override
  String get keep => 'behalten';
  @override
  String get clear => 'Leeren';
  @override
  String get search => 'Suche';
  @override
  String get done => 'Erledigt';
  @override
  String get divider => 'Trennlinie';
  @override
  String get minimize => 'Minimieren';
  @override
  String get maximize => 'Maximieren';
  @override
  String get cut => 'Ausschneiden';
  @override
  String get copy => 'Kopieren';
  @override
  String get paste => 'Einfügen';
  @override
  String get selectAll => 'Alles auswählen';
  @override
  String get delete => 'Löschen';
  @override
  String get lookUp => 'Nachschlagen';
  @override
  String get searchWeb => 'Im Web suchen';
  @override
  String get share => 'Teilen';
  @override
  String get scanText => 'Text scannen';
  @override
  String get moveUp => 'Nach oben';
  @override
  String get moveDown => 'Nach unten';
  @override
  String get moveLeft => 'Nach links';
  @override
  String get moveRight => 'Nach rechts';
  @override
  String get doneArranging => 'Anordnen beenden';
  @override
  String get unpin => 'Lösen';
  @override
  String get path => 'Pfad';
  @override
  String contentsOf(String place) => 'Inhalt von $place';
  @override
  String get placesBetween => 'Orte dazwischen';
  @override
  String get emoji => 'Emoji';
  @override
  String get hideSidebar => 'Seitenleiste ausblenden';
  @override
  String get showSidebar => 'Seitenleiste einblenden';
  @override
  String get addHere => 'Hier hinzufügen';
  @override
  String selectedCount(int count) => '$count ausgewählt';
  @override
  String get clearSelection => 'Auswahl aufheben';
  @override
  String get selectionCleared => 'Auswahl aufgehoben';
  @override
  String get loading => 'Wird geladen';
  @override
  String sortBy(String column) => 'Nach $column sortieren';
  @override
  String get ascending => 'aufsteigend';
  @override
  String get descending => 'absteigend';
  @override
  String widthOf(String column) => 'Breite von $column';

  @override
  String get keyControl => 'Strg';
  @override
  String get keyShift => 'Umschalt';
  @override
  String get keyAlt => 'Alt';
  @override
  String get keySuper => 'Super';
  @override
  String get keyEscape => 'Esc';
  @override
  String get keyDelete => 'Entf';
  @override
  String get keyBackspace => 'Rücktaste';
  @override
  String get keySpace => 'Leertaste';
  @override
  String get keyTab => 'Tab';
  @override
  String get keyHome => 'Pos1';
  @override
  String get keyEnd => 'Ende';
  @override
  String get keyPageUp => 'Bild↑';
  @override
  String get keyPageDown => 'Bild↓';
  @override
  String get keyInsert => 'Einfg';

  @override
  String withNew(String label, int count) => '$label, $count neu';

  @override
  String ago(KAgo ago) => switch (ago) {
        KJustNow() => 'Gerade eben',
        KYesterday() => 'Gestern',
        KAgoCount(:final count, :final unit) => 'vor $count ${_unit(unit, count == 1)}',
      };

  // Weekdays and months are nouns, written with a capital.
  @override
  String day(DateTime day) => '${_weekdays[day.weekday - 1]}, ${day.day}. ${_months[day.month - 1]}';

  static const _weekdays = ['Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag', 'Sonntag'];
  static const _months = [
    'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', //
    'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember',
  ];

  // In the dative, after "vor".
  static String _unit(KAgoUnit unit, bool one) => switch (unit) {
        KAgoUnit.minute => one ? 'Minute' : 'Minuten',
        KAgoUnit.hour => one ? 'Stunde' : 'Stunden',
        KAgoUnit.day => one ? 'Tag' : 'Tagen',
        KAgoUnit.week => one ? 'Woche' : 'Wochen',
        KAgoUnit.month => one ? 'Monat' : 'Monaten',
        KAgoUnit.year => one ? 'Jahr' : 'Jahren',
      };
}

class _KLocalizationsDelegate extends LocalizationsDelegate<KLocalizations> {
  const _KLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => KLocalizations.supportedLocales.any((l) => l.languageCode == locale.languageCode);

  @override
  Future<KLocalizations> load(Locale locale) => SynchronousFuture(switch (locale.languageCode) {
        'de' => const KLocalizationsDe(),
        _ => const KLocalizationsEn(),
      });

  @override
  bool shouldReload(_KLocalizationsDelegate old) => false;
}

/// Flutter's own words, which the widgets layer asks for in every language
/// an app supports: its English, which says which way text runs, left to
/// right in both. The design system's words, which a person reads, are
/// [KLocalizations]'.
class KWidgetsLocalizationsDelegate extends LocalizationsDelegate<WidgetsLocalizations> {
  const KWidgetsLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => KLocalizations.supportedLocales.any((l) => l.languageCode == locale.languageCode);

  @override
  Future<WidgetsLocalizations> load(Locale locale) => DefaultWidgetsLocalizations.load(locale);

  @override
  bool shouldReload(KWidgetsLocalizationsDelegate old) => false;
}

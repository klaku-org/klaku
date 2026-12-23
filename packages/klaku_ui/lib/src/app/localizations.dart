import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A relative time as counted before formatting, which [KLocalizations.ago]
/// formats in each language.
sealed class KAgo {
  const KAgo();
}

/// Less than a minute ago, or in the future because of clock skew.
class KJustNow extends KAgo {
  const KJustNow();
}

/// The previous calendar day.
class KYesterday extends KAgo {
  const KYesterday();
}

/// [count] [unit]s ago.
class KAgoCount extends KAgo {
  const KAgoCount(this.count, this.unit);

  final int count;
  final KAgoUnit unit;
}

enum KAgoUnit { minute, hour, day, week, month, year }

/// Every string the design system displays or announces to screen readers, in
/// the app's language: English or German. Words the chrome shows in lowercase
/// are lowercase in English and follow German capitalization in German, where
/// nouns are capitalized: lowercase is chosen per word per language, never
/// applied with `toLowerCase`.
///
/// [KApp] provides these, plus Flutter's own strings, in both languages; each
/// app provides its own strings.
@immutable
abstract class KLocalizations {
  const KLocalizations();

  /// The supported languages.
  static const supportedLocales = [Locale('en'), Locale('de')];

  static const LocalizationsDelegate<KLocalizations> delegate = _KLocalizationsDelegate();

  /// The strings for [context]'s app. Falls back to English when there are
  /// none, as in a test without an app.
  static KLocalizations of(BuildContext context) =>
      Localizations.of<KLocalizations>(context, KLocalizations) ?? const KLocalizationsEn();

  /// Screen reader value for a button whose action is in progress.
  String get working;

  /// The menu that overflowing commands fold into. Lowercase in English.
  String get more;

  /// Close a window, dialog or panel.
  String get close;

  /// Go back to the screen this one was opened from.
  String get back;

  /// Screen reader label for the area behind a dialog, which dismisses it.
  String get dismiss;

  /// A dialog's cancel button.
  String get cancel;

  /// What a confirmation says when an agent, not the person, asks for
  /// something that destroys.
  String get agentAsks;

  /// The cancel option of an inline confirmation. Lowercase in English.
  String get keep;

  /// Clear a field.
  String get clear;

  /// A search field's placeholder. Lowercase in English.
  String get search;

  /// Screen reader label for a completed step.
  String get done;

  /// Screen reader label for the divider between two panes.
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

  /// Screen reader label for a trail of the places above a screen.
  String get path;

  /// Screen reader label for a trail step's chevron button, which opens a menu
  /// of [place]'s contents.
  String contentsOf(String place);

  /// Screen reader label for the ellipsis button that a long trail collapses
  /// its middle steps into.
  String get placesBetween;

  /// Screen reader label for the emoji picker a text field opens with Ctrl+.
  String get emoji;

  /// Labels for the buttons that hide and show a window's sidebar.
  String get hideSidebar;
  String get showSidebar;

  /// The action offered when long-pressing an empty spot on a board.
  String get addHere;

  /// The number of items selected for a bulk action, e.g. `3 selected`.
  String selectedCount(int count);

  /// Exit multi-selection.
  String get clearSelection;

  /// Screen reader announcement when multi-selection ends.
  String get selectionCleared;

  /// Screen reader label for the loading dots shown while something is fetched
  /// or read.
  String get loading;

  /// Screen reader label for a column header, describing what pressing it does.
  String sortBy(String column);

  /// Screen reader labels for a column's sort direction.
  String get ascending;
  String get descending;

  /// Screen reader label for a column header's resize handle.
  String widthOf(String column);

  /// Key names as printed on keyboards in this language, for formatting
  /// shortcuts ([shortcut]).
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

  /// A shortcut as shown next to its command: `Ctrl+Shift+N`, or
  /// `Strg+Umschalt+N` in German; on macOS, the modifier symbols `⌃ ⇧ N`, as
  /// macOS menus show shortcuts.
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
      _ when key.keyId & LogicalKeyboardKey.planeMask == 0 => String.fromCharCode(
        key.keyId & LogicalKeyboardKey.valueMask,
      ).toUpperCase(),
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

  /// Screen reader label for a tile with [count] new items, e.g.
  /// `Messages, 2 new`.
  String withNew(String label, int count);

  /// Formats [ago], e.g. `5 minutes ago`.
  String ago(KAgo ago);

  /// A date as a home screen shows it under the time, with weekday and date,
  /// e.g. `monday 14 december`. Lowercase in English.
  String day(DateTime day);
}

/// English strings.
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
  String get agentAsks => 'An agent asks to do this.';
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

/// German strings.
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
  String get agentAsks => 'Ein Agent bittet darum, das zu tun.';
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

/// Flutter's own widgets-layer strings, which it requests for every language an
/// app supports. Provides Flutter's English strings for both languages, since
/// both are left-to-right. The user-facing strings are [KLocalizations]'.
class KWidgetsLocalizationsDelegate extends LocalizationsDelegate<WidgetsLocalizations> {
  const KWidgetsLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => KLocalizations.supportedLocales.any((l) => l.languageCode == locale.languageCode);

  @override
  Future<WidgetsLocalizations> load(Locale locale) => DefaultWidgetsLocalizations.load(locale);

  @override
  bool shouldReload(KWidgetsLocalizationsDelegate old) => false;
}

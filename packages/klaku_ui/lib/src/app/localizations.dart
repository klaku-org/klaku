import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../l10n/generated/klaku_strings.dart';

/// A relative time as counted before formatting, which [KLocalizations.ago]
/// formats in each language.
///
/// {@category App}
sealed class KAgo {
  const KAgo();
}

/// Less than a minute ago, or in the future because of clock skew.
///
/// {@category App}
class KJustNow extends KAgo {
  const KJustNow();
}

/// The previous calendar day.
///
/// {@category App}
class KYesterday extends KAgo {
  const KYesterday();
}

/// [count] [unit]s ago.
///
/// {@category App}
class KAgoCount extends KAgo {
  const KAgoCount(this.count, this.unit);

  final int count;
  final KAgoUnit unit;
}

/// {@category App}
enum KAgoUnit { minute, hour, day, week, month, year }

/// Every string the design system displays or announces to screen readers, in
/// the app's language: English or German. Words the chrome shows in lowercase
/// are lowercase in English and follow German capitalization in German, where
/// nouns are capitalized: lowercase is chosen per word per language, never
/// applied with `toLowerCase`.
///
/// [KApp] provides these, plus Flutter's own strings, in both languages; each
/// app provides its own strings.
///
/// {@category App}
@immutable
class KLocalizations {
  const KLocalizations(this._strings);

  /// The strings in [locale]'s language, English where Klaku has none.
  factory KLocalizations.forLocale(Locale locale) => KLocalizations(
    KlakuStrings.delegate.isSupported(locale) ? lookupKlakuStrings(locale) : lookupKlakuStrings(const Locale('en')),
  );

  /// The words as generated from `lib/l10n`.
  final KlakuStrings _strings;

  /// The supported languages.
  static const supportedLocales = KlakuStrings.supportedLocales;

  static const LocalizationsDelegate<KLocalizations> delegate = _KLocalizationsDelegate();

  /// The strings for [context]'s app. Falls back to English when there are
  /// none, as in a test without an app.
  static KLocalizations of(BuildContext context) =>
      Localizations.of<KLocalizations>(context, KLocalizations) ?? KLocalizations.forLocale(const Locale('en'));

  /// Screen reader value for a button whose action is in progress.
  String get working => _strings.working;

  /// The menu that overflowing commands fold into. Lowercase in English.
  String get more => _strings.more;

  /// Close a window, dialog or panel.
  String get close => _strings.close;

  /// Go back to the screen this one was opened from.
  String get back => _strings.back;

  /// Screen reader label for the area behind a dialog, which dismisses it.
  String get dismiss => _strings.dismiss;

  /// A dialog's cancel button.
  String get cancel => _strings.cancel;

  /// What a confirmation says when an agent, not the person, asks for
  /// something that destroys.
  String get agentAsks => _strings.agentAsks;

  /// The cancel option of an inline confirmation. Lowercase in English.
  String get keep => _strings.keep;

  /// Clear a field.
  String get clear => _strings.clear;

  /// A search field's placeholder. Lowercase in English.
  String get search => _strings.search;

  /// Screen reader label for a completed step.
  String get done => _strings.done;

  /// Screen reader label for the divider between two panes.
  String get divider => _strings.divider;

  String get minimize => _strings.minimize;
  String get maximize => _strings.maximize;

  String get cut => _strings.cut;
  String get copy => _strings.copy;
  String get paste => _strings.paste;
  String get selectAll => _strings.selectAll;
  String get delete => _strings.delete;
  String get lookUp => _strings.lookUp;
  String get searchWeb => _strings.searchWeb;
  String get share => _strings.share;
  String get scanText => _strings.scanText;

  String get moveUp => _strings.moveUp;
  String get moveDown => _strings.moveDown;
  String get moveLeft => _strings.moveLeft;
  String get moveRight => _strings.moveRight;
  String get doneArranging => _strings.doneArranging;
  String get unpin => _strings.unpin;

  /// Screen reader label for a trail of the places above a screen.
  String get path => _strings.path;

  /// Screen reader label for a trail step's chevron button, which opens a menu
  /// of [place]'s contents.
  String contentsOf(String place) => _strings.contentsOf(place);

  /// Screen reader label for the ellipsis button that a long trail collapses
  /// its middle steps into.
  String get placesBetween => _strings.placesBetween;

  /// Screen reader label for the emoji picker a text field opens with Ctrl+.
  String get emoji => _strings.emoji;

  /// Labels for the buttons that hide and show a window's sidebar.
  String get hideSidebar => _strings.hideSidebar;
  String get showSidebar => _strings.showSidebar;

  /// The action offered when long-pressing an empty spot on a board.
  String get addHere => _strings.addHere;

  /// The number of items selected for a bulk action, e.g. `3 selected`.
  String selectedCount(int count) => _strings.selectedCount(count);

  /// Exit multi-selection.
  String get clearSelection => _strings.clearSelection;

  /// Screen reader announcement when multi-selection ends.
  String get selectionCleared => _strings.selectionCleared;

  /// Screen reader label for the loading dots shown while something is fetched
  /// or read.
  String get loading => _strings.loading;

  /// Screen reader label for a column header, describing what pressing it does.
  String sortBy(String column) => _strings.sortBy(column);

  /// Screen reader labels for a column's sort direction.
  String get ascending => _strings.ascending;
  String get descending => _strings.descending;

  /// Screen reader label for a column header's resize handle.
  String widthOf(String column) => _strings.widthOf(column);

  /// Key names as printed on keyboards in this language, for formatting
  /// shortcuts ([shortcut]).
  String get keyControl => _strings.keyControl;
  String get keyShift => _strings.keyShift;
  String get keyAlt => _strings.keyAlt;
  String get keySuper => _strings.keySuper;
  String get keyEscape => _strings.keyEscape;
  String get keyDelete => _strings.keyDelete;
  String get keyBackspace => _strings.keyBackspace;
  String get keySpace => _strings.keySpace;
  String get keyTab => _strings.keyTab;
  String get keyHome => _strings.keyHome;
  String get keyEnd => _strings.keyEnd;
  String get keyPageUp => _strings.keyPageUp;
  String get keyPageDown => _strings.keyPageDown;
  String get keyInsert => _strings.keyInsert;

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
  String withNew(String label, int count) => _strings.withNew(label, count);

  /// Formats [ago], e.g. `5 minutes ago`.
  String ago(KAgo ago) => switch (ago) {
    KJustNow() => _strings.justNow,
    KYesterday() => _strings.yesterday,
    KAgoCount(:final count, :final unit) => switch (unit) {
      KAgoUnit.minute => _strings.minutesAgo(count),
      KAgoUnit.hour => _strings.hoursAgo(count),
      KAgoUnit.day => _strings.daysAgo(count),
      KAgoUnit.week => _strings.weeksAgo(count),
      KAgoUnit.month => _strings.monthsAgo(count),
      KAgoUnit.year => _strings.yearsAgo(count),
    },
  };

  /// A date as a home screen shows it under the time, with weekday and date,
  /// e.g. `monday 14 december`. Lowercase in English.
  String day(DateTime day) =>
      _strings.day(_strings.weekday(_weekdays[day.weekday - 1]), day.day, _strings.month(_months[day.month - 1]));

  // The keys the weekday and month messages choose by.
  static const _weekdays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
  static const _months = [
    'january', 'february', 'march', 'april', 'may', 'june', //
    'july', 'august', 'september', 'october', 'november', 'december',
  ];
}

class _KLocalizationsDelegate extends LocalizationsDelegate<KLocalizations> {
  const _KLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => KlakuStrings.delegate.isSupported(locale);

  @override
  Future<KLocalizations> load(Locale locale) => SynchronousFuture(KLocalizations.forLocale(locale));

  @override
  bool shouldReload(_KLocalizationsDelegate old) => false;
}

/// Flutter's own widgets-layer strings, which it requests for every language an
/// app supports. Provides Flutter's English strings for both languages, since
/// both are left-to-right. The user-facing strings are [KLocalizations]'.
///
/// {@category App}
class KWidgetsLocalizationsDelegate extends LocalizationsDelegate<WidgetsLocalizations> {
  const KWidgetsLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => KLocalizations.supportedLocales.any((l) => l.languageCode == locale.languageCode);

  @override
  Future<WidgetsLocalizations> load(Locale locale) => DefaultWidgetsLocalizations.load(locale);

  @override
  bool shouldReload(KWidgetsLocalizationsDelegate old) => false;
}

import 'package:flutter/foundation.dart';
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

  /// Close a window, a dialog, a panel.
  String get close;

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

  /// A tile with [count] new things: `Messages, 2 new`.
  String withNew(String label, int count);

  /// [ago] in words: `5 minutes ago`.
  String ago(KAgo ago);
}

/// English.
class KLocalizationsEn extends KLocalizations {
  const KLocalizationsEn();

  @override
  String get close => 'Close';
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
  String withNew(String label, int count) => '$label, $count new';

  @override
  String ago(KAgo ago) => switch (ago) {
        KJustNow() => 'Just now',
        KYesterday() => 'Yesterday',
        KAgoCount(:final count, :final unit) => count == 1 ? '1 ${unit.name} ago' : '$count ${unit.name}s ago',
      };
}

/// German.
class KLocalizationsDe extends KLocalizations {
  const KLocalizationsDe();

  @override
  String get close => 'Schließen';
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
  String withNew(String label, int count) => '$label, $count neu';

  @override
  String ago(KAgo ago) => switch (ago) {
        KJustNow() => 'Gerade eben',
        KYesterday() => 'Gestern',
        KAgoCount(:final count, :final unit) => 'vor $count ${_unit(unit, count == 1)}',
      };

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

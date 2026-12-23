// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'klaku_strings.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class KlakuStringsDe extends KlakuStrings {
  KlakuStringsDe([String locale = 'de']) : super(locale);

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
  String get clearSelection => 'Auswahl aufheben';

  @override
  String get selectionCleared => 'Auswahl aufgehoben';

  @override
  String get loading => 'Wird geladen';

  @override
  String get ascending => 'aufsteigend';

  @override
  String get descending => 'absteigend';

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
  String withNew(String label, int count) {
    return '$label, $count neu';
  }

  @override
  String get justNow => 'Gerade eben';

  @override
  String get yesterday => 'Gestern';

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Minuten', one: '1 Minute');
    return 'vor $_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Stunden', one: '1 Stunde');
    return 'vor $_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Tagen', one: '1 Tag');
    return 'vor $_temp0';
  }

  @override
  String weeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Wochen', one: '1 Woche');
    return 'vor $_temp0';
  }

  @override
  String monthsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Monaten', one: '1 Monat');
    return 'vor $_temp0';
  }

  @override
  String yearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Jahren', one: '1 Jahr');
    return 'vor $_temp0';
  }

  @override
  String weekday(String weekday) {
    String _temp0 = intl.Intl.selectLogic(weekday, {
      'monday': 'Montag',
      'tuesday': 'Dienstag',
      'wednesday': 'Mittwoch',
      'thursday': 'Donnerstag',
      'friday': 'Freitag',
      'saturday': 'Samstag',
      'sunday': 'Sonntag',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String month(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'january': 'Januar',
      'february': 'Februar',
      'march': 'März',
      'april': 'April',
      'may': 'Mai',
      'june': 'Juni',
      'july': 'Juli',
      'august': 'August',
      'september': 'September',
      'october': 'Oktober',
      'november': 'November',
      'december': 'Dezember',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String day(String weekday, int day, String month) {
    return '$weekday, $day. $month';
  }

  @override
  String contentsOf(String place) {
    return 'Inhalt von $place';
  }

  @override
  String selectedCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String sortBy(String column) {
    return 'Nach $column sortieren';
  }

  @override
  String widthOf(String column) {
    return 'Breite von $column';
  }
}

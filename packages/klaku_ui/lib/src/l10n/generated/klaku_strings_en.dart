// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'klaku_strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class KlakuStringsEn extends KlakuStrings {
  KlakuStringsEn([String locale = 'en']) : super(locale);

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
  String get clearSelection => 'Clear selection';

  @override
  String get selectionCleared => 'Selection cleared';

  @override
  String get loading => 'Loading';

  @override
  String get ascending => 'ascending';

  @override
  String get descending => 'descending';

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
  String withNew(String label, int count) {
    return '$label, $count new';
  }

  @override
  String get justNow => 'Just now';

  @override
  String get yesterday => 'Yesterday';

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count minutes ago', one: '1 minute ago');
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count hours ago', one: '1 hour ago');
    return '$_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days ago', one: '1 day ago');
    return '$_temp0';
  }

  @override
  String weeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count weeks ago', one: '1 week ago');
    return '$_temp0';
  }

  @override
  String monthsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count months ago', one: '1 month ago');
    return '$_temp0';
  }

  @override
  String yearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count years ago', one: '1 year ago');
    return '$_temp0';
  }

  @override
  String weekday(String weekday) {
    String _temp0 = intl.Intl.selectLogic(weekday, {
      'monday': 'monday',
      'tuesday': 'tuesday',
      'wednesday': 'wednesday',
      'thursday': 'thursday',
      'friday': 'friday',
      'saturday': 'saturday',
      'sunday': 'sunday',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String month(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'january': 'january',
      'february': 'february',
      'march': 'march',
      'april': 'april',
      'may': 'may',
      'june': 'june',
      'july': 'july',
      'august': 'august',
      'september': 'september',
      'october': 'october',
      'november': 'november',
      'december': 'december',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String day(String weekday, int day, String month) {
    return '$weekday $day $month';
  }

  @override
  String contentsOf(String place) {
    return 'What is in $place';
  }

  @override
  String selectedCount(int count) {
    return '$count selected';
  }

  @override
  String sortBy(String column) {
    return 'Sort by $column';
  }

  @override
  String widthOf(String column) {
    return 'Width of $column';
  }
}

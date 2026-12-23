// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'files_strings.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class FilesStringsDe extends FilesStrings {
  FilesStringsDe([String locale = 'de']) : super(locale);

  @override
  String get sortName => 'Name';

  @override
  String get sortKind => 'Art';

  @override
  String get sortModified => 'Zuletzt geändert';

  @override
  String get columnModified => 'Geändert';

  @override
  String get showAs => 'Anzeigen als';

  @override
  String get tiles => 'Kacheln';

  @override
  String get list => 'Liste';

  @override
  String get sortBy => 'Sortieren nach';

  @override
  String get ascending => 'Aufsteigend';

  @override
  String get descending => 'Absteigend';

  @override
  String get view => 'Ansicht';

  @override
  String searchIn(String name) {
    return '$name durchsuchen';
  }

  @override
  String get addHere => 'Hier hinzufügen';

  @override
  String get addHereTitle => 'hier hinzufügen';

  @override
  String get moveAction => 'verschieben';

  @override
  String get trashAction => 'wegwerfen';

  @override
  String reading(String name) {
    return '$name wird gelesen';
  }

  @override
  String get sizeSmall => 'Klein';

  @override
  String get sizeMedium => 'Mittel';

  @override
  String get sizeWide => 'Breit';

  @override
  String get open => 'Öffnen';

  @override
  String get choose => 'Auswählen';

  @override
  String get iconColour => 'Farbe des Symbols';

  @override
  String get arrange => 'Anordnen';

  @override
  String get rename => 'Umbenennen';

  @override
  String get moveTo => 'Verschieben nach…';

  @override
  String get keepInSidebar => 'In der Seitenleiste behalten';

  @override
  String get moveToTrash => 'In den Papierkorb';

  @override
  String get nothingFound => 'nichts gefunden';

  @override
  String nothingCalled(String name, String query) {
    return 'Nichts in $name heißt „$query“.';
  }

  @override
  String get accessTitle => 'Deine Dateien, alle';

  @override
  String get accessMessage =>
      'Klaku Files zeigt die Dateien auf deinem Telefon und verschiebt, benennt und wirft sie weg, wie du es willst, und braucht dafür deine Erlaubnis, deinen Speicher zu nutzen.';

  @override
  String get allowAccess => 'Zugriff erlauben';

  @override
  String get newFolder => 'Neuer Ordner';

  @override
  String get make => 'Anlegen';

  @override
  String get settings => 'Einstellungen';

  @override
  String get settingsTooltip => 'Einstellungen';

  @override
  String get forEveryApp => 'Für jede Klaku-App';

  @override
  String get transparency => 'Transparenzeffekte';

  @override
  String get transparencyHint => 'Das Hintergrundbild scheint mattiert durch';

  @override
  String get apps => 'Apps';

  @override
  String get allApps => 'Alle Apps';

  @override
  String get searchApps => 'Apps durchsuchen';

  @override
  String get pinToHome => 'Auf den Startbildschirm';

  @override
  String noAppCalled(String query) {
    return 'Keine App heißt „$query“.';
  }

  @override
  String get launch => 'starten';

  @override
  String items(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Objekte', one: '1 Objekt');
    return '$_temp0';
  }

  @override
  String ejectPlace(String name) {
    return '$name auswerfen';
  }

  @override
  String get removeFromSidebar => 'Aus der Seitenleiste entfernen';

  @override
  String get places => 'Orte';

  @override
  String get kept => 'behalten';

  @override
  String get devices => 'Geräte';

  @override
  String moveWhatTo(String what) {
    return '$what verschieben nach';
  }

  @override
  String get nowhere => 'Von hier aus gibt es keinen anderen Ort dafür.';

  @override
  String get name => 'Name';

  @override
  String eachIsFile(String folder) {
    return 'Jedes ist eine Datei in $folder';
  }

  @override
  String get opensInPlace => 'Öffnet sich hier';

  @override
  String get anApp => 'Eine App';

  @override
  String get fileThatStarts => 'Eine Datei, die sie startet';

  @override
  String get fileFromElsewhere => 'Eine Datei von woanders';

  @override
  String get movedHere => 'Hierher verschoben';

  @override
  String kind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'folder': 'Ordner',
      'text': 'Text',
      'picture': 'Bild',
      'app': 'App',
      'other': 'Datei',
    });
    return '$_temp0';
  }

  @override
  String get undo => 'rückgängig';

  @override
  String couldNotOpen(String name, String detail) {
    return '$name konnte nicht geöffnet werden: $detail';
  }

  @override
  String couldNotStart(String app, String detail) {
    return '$app konnte nicht gestartet werden: $detail';
  }

  @override
  String pinned(String app) {
    return '$app ist auf dem Startbildschirm';
  }

  @override
  String couldNotPin(String app, String detail) {
    return '$app konnte nicht auf den Startbildschirm: $detail';
  }

  @override
  String couldNotKeepSettings(String detail) {
    return 'Die Einstellungen konnten nicht gespeichert werden: $detail';
  }

  @override
  String canBeTakenOut(String device) {
    return '$device kann entfernt werden';
  }

  @override
  String couldNotEject(String device, String detail) {
    return '$device konnte nicht ausgeworfen werden: $detail';
  }

  @override
  String couldNotTrash(String name, String detail) {
    return '$name konnte nicht in den Papierkorb: $detail';
  }

  @override
  String movedToTrash(String what) {
    return '$what in den Papierkorb verschoben';
  }

  @override
  String moved(String what, String where) {
    return '$what nach $where verschoben';
  }

  @override
  String get home => 'Persönlicher Ordner';

  @override
  String couldNotMove(String detail) {
    return 'Das konnte nicht verschoben werden: $detail';
  }

  @override
  String failed(String detail) {
    return 'Das ging nicht: $detail';
  }

  @override
  String couldNotPutBack(String name, String detail) {
    return '$name konnte nicht zurückgelegt werden: $detail';
  }

  @override
  String cannot(String problem, String name) {
    String _temp0 = intl.Intl.selectLogic(problem, {
      'badName': '„$name“ ist kein möglicher Dateiname.',
      'taken': 'Hier gibt es schon etwas namens „$name“.',
      'intoItself': '„$name“ kann nicht in sich selbst.',
      'other': 'Wo „$name“ war, ist jetzt etwas anderes.',
    });
    return '$_temp0';
  }

  @override
  String get folder => 'Ordner';

  @override
  String get go => 'gehe zu';

  @override
  String get back => 'zurück';

  @override
  String get forward => 'vor';

  @override
  String get up => 'nach oben';

  @override
  String get reload => 'neu laden';

  @override
  String get search => 'suchen';
}

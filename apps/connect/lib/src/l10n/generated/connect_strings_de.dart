// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'connect_strings.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class ConnectStringsDe extends ConnectStrings {
  ConnectStringsDe([String locale = 'de']) : super(locale);

  @override
  String get devices => 'Geräte';

  @override
  String get pairDevice => 'Gerät koppeln';

  @override
  String get notRunningReason => 'Klaku Connect läuft nicht';

  @override
  String get reaching => 'Dienst wird erreicht';

  @override
  String get notRunning => 'läuft nicht';

  @override
  String startService(String service) {
    String _temp0 = intl.Intl.selectLogic(service, {
      'byApp': 'Der Dienst ist nicht gestartet. Öffne die App noch einmal, um es erneut zu versuchen.',
      'other': 'Starte ihn mit klaku-connect serve oder seiner systemd-Unit.',
    });
    return '$_temp0';
  }

  @override
  String get tryAgain => 'Erneut versuchen';

  @override
  String thisDevice(String name) {
    return 'Dieses Gerät heißt $name';
  }

  @override
  String get unnamed => 'unbenannt';

  @override
  String get noDevices => 'noch keine Geräte';

  @override
  String get noDevicesMessage => 'Kopple ein anderes Gerät, um es aus jeder Klaku-App zu erreichen.';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String pinged(String milliseconds, String direct) {
    String _temp0 = intl.Intl.selectLogic(direct, {'true': 'direkt', 'other': 'über ein Relay'});
    return '$milliseconds ms, $_temp0';
  }

  @override
  String get noAnswer => 'Keine Antwort';

  @override
  String get ping => 'Anpingen';

  @override
  String get forget => 'Vergessen';

  @override
  String forgetTitle(String name) {
    return '$name vergessen?';
  }

  @override
  String get forgetMessage => 'Es vergisst dann auch dieses Gerät. Erneutes Koppeln braucht eine neue Einladung.';

  @override
  String forgot(String name) {
    return '$name hat dieses Gerät vergessen';
  }

  @override
  String couldNotForget(String name, String detail) {
    return '$name konnte nicht vergessen werden: $detail';
  }

  @override
  String get scan => 'scannen';

  @override
  String get pointCamera => 'Richte die Kamera auf den Code, den das andere Gerät zeigt.';

  @override
  String get camera => 'Kamera';

  @override
  String cameraProblem(String problem) {
    String _temp0 = intl.Intl.selectLogic(problem, {
      'denied': 'Klaku Connect darf die Kamera nicht nutzen. Erlaube es in den Einstellungen des Telefons oder füge die Einladung ein.',
      'unsupported': 'Dieses Gerät hat keine Kamera zum Scannen. Füge die Einladung ein.',
      'other': 'Die Kamera ist nicht gestartet. Füge stattdessen die Einladung ein.',
    });
    return '$_temp0';
  }

  @override
  String get pair => 'koppeln';

  @override
  String get showThis => 'Zeig das dem anderen Gerät oder schick ihm den Text darunter.';

  @override
  String get invitation => 'Die Einladung dieses Geräts';

  @override
  String get copy => 'Kopieren';

  @override
  String get copied => 'Kopiert';

  @override
  String get makingInvitation => 'Einladung wird erstellt';

  @override
  String get pairWithAnother => 'Mit einem anderen Gerät koppeln';

  @override
  String get pasteInvitation => 'Füge die Einladung ein, die es zeigt.';

  @override
  String get pasteOrScan => 'Füge die Einladung ein, die es zeigt, oder scanne seinen Code.';

  @override
  String get itsInvitation => 'Seine Einladung';

  @override
  String get pairing => 'Wird gekoppelt…';

  @override
  String get pairButton => 'Koppeln';

  @override
  String get scanCode => 'Seinen Code scannen';
}

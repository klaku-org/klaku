// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'connect_strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class ConnectStringsEn extends ConnectStrings {
  ConnectStringsEn([String locale = 'en']) : super(locale);

  @override
  String get devices => 'devices';

  @override
  String get pairDevice => 'Pair a device';

  @override
  String get notRunningReason => 'Klaku Connect is not running';

  @override
  String get reaching => 'Reaching the service';

  @override
  String get notRunning => 'not running';

  @override
  String startService(String service) {
    String _temp0 = intl.Intl.selectLogic(service, {
      'byApp': 'The service did not start. Open the app again to try once more.',
      'other': 'Start it with klaku-connect serve, or its systemd unit.',
    });
    return '$_temp0';
  }

  @override
  String get tryAgain => 'Try again';

  @override
  String thisDevice(String name) {
    return 'This device is $name';
  }

  @override
  String get unnamed => 'unnamed';

  @override
  String get noDevices => 'no devices yet';

  @override
  String get noDevicesMessage => 'Pair another device to reach it from every Klaku app.';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String pinged(String milliseconds, String direct) {
    String _temp0 = intl.Intl.selectLogic(direct, {'true': 'direct', 'other': 'through a relay'});
    return '$milliseconds ms, $_temp0';
  }

  @override
  String get noAnswer => 'No answer';

  @override
  String get ping => 'Ping';

  @override
  String get forget => 'Forget';

  @override
  String forgetTitle(String name) {
    return 'Forget $name?';
  }

  @override
  String get forgetMessage => 'It forgets this device too. Pairing again takes a new invitation.';

  @override
  String forgot(String name) {
    return '$name forgot this device';
  }

  @override
  String couldNotForget(String name, String detail) {
    return 'Could not forget $name: $detail';
  }

  @override
  String get scan => 'scan';

  @override
  String get pointCamera => 'Point the camera at the code the other device shows.';

  @override
  String get camera => 'Camera';

  @override
  String cameraProblem(String problem) {
    String _temp0 = intl.Intl.selectLogic(problem, {
      'denied': 'Klaku Connect may not use the camera. Allow it in the phone’s settings, or paste the invitation.',
      'unsupported': 'This device has no camera to scan with. Paste the invitation.',
      'other': 'The camera did not start. Paste the invitation instead.',
    });
    return '$_temp0';
  }

  @override
  String get pair => 'pair';

  @override
  String get showThis => 'Show this to the other device, or send it the text under it.';

  @override
  String get invitation => 'This device’s invitation';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get makingInvitation => 'Making an invitation';

  @override
  String get pairWithAnother => 'Pair with another device';

  @override
  String get pasteInvitation => 'Paste the invitation it shows.';

  @override
  String get pasteOrScan => 'Paste the invitation it shows, or scan its code.';

  @override
  String get itsInvitation => 'Its invitation';

  @override
  String get pairing => 'Pairing…';

  @override
  String get pairButton => 'Pair';

  @override
  String get scanCode => 'Scan its code';
}

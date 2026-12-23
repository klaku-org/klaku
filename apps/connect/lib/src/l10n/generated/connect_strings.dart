import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'connect_strings_de.dart';
import 'connect_strings_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of ConnectStrings
/// returned by `ConnectStrings.of(context)`.
///
/// Applications need to include `ConnectStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/connect_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: ConnectStrings.localizationsDelegates,
///   supportedLocales: ConnectStrings.supportedLocales,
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
/// be consistent with the languages listed in the ConnectStrings.supportedLocales
/// property.
abstract class ConnectStrings {
  ConnectStrings(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static ConnectStrings? of(BuildContext context) {
    return Localizations.of<ConnectStrings>(context, ConnectStrings);
  }

  static const LocalizationsDelegate<ConnectStrings> delegate = _ConnectStringsDelegate();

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

  /// The first screen's title, the devices paired with this one. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'devices'**
  String get devices;

  /// Tooltip of the button that opens pairing.
  ///
  /// In en, this message translates to:
  /// **'Pair a device'**
  String get pairDevice;

  /// Why pairing cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'Klaku Connect is not running'**
  String get notRunningReason;

  /// While the app reaches the service.
  ///
  /// In en, this message translates to:
  /// **'Reaching the service'**
  String get reaching;

  /// Title when no service answers. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'not running'**
  String get notRunning;

  /// What to do when no service answers, by how it runs: started by the app (byApp), or a daemon.
  ///
  /// In en, this message translates to:
  /// **'{service, select, byApp{The service did not start. Open the app again to try once more.} other{Start it with klaku-connect serve, or its systemd unit.}}'**
  String startService(String service);

  /// Button that reaches the service again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// This device's name, under the title.
  ///
  /// In en, this message translates to:
  /// **'This device is {name}'**
  String thisDevice(String name);

  /// This device's name before it is known.
  ///
  /// In en, this message translates to:
  /// **'unnamed'**
  String get unnamed;

  /// Title when no device is paired. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'no devices yet'**
  String get noDevices;

  /// Under the title when no device is paired.
  ///
  /// In en, this message translates to:
  /// **'Pair another device to reach it from every Klaku app.'**
  String get noDevicesMessage;

  /// A paired device that can be reached now.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// A paired device that cannot be reached now.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// How a ping went: its round trip, and whether directly or through a relay.
  ///
  /// In en, this message translates to:
  /// **'{milliseconds} ms, {direct, select, true{direct} other{through a relay}}'**
  String pinged(String milliseconds, String direct);

  /// A ping that was not answered.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get noAnswer;

  /// Button that pings a paired device.
  ///
  /// In en, this message translates to:
  /// **'Ping'**
  String get ping;

  /// Button, and command, that forgets a paired device.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get forget;

  /// Asks before forgetting a paired device.
  ///
  /// In en, this message translates to:
  /// **'Forget {name}?'**
  String forgetTitle(String name);

  /// What forgetting a paired device does.
  ///
  /// In en, this message translates to:
  /// **'It forgets this device too. Pairing again takes a new invitation.'**
  String get forgetMessage;

  /// A paired device forgot this one.
  ///
  /// In en, this message translates to:
  /// **'{name} forgot this device'**
  String forgot(String name);

  /// Forgetting failed; detail is the service's reason, as it gives it.
  ///
  /// In en, this message translates to:
  /// **'Could not forget {name}: {detail}'**
  String couldNotForget(String name, String detail);

  /// The scanning screen's title. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'scan'**
  String get scan;

  /// How to scan.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the code the other device shows.'**
  String get pointCamera;

  /// Screen reader label of the camera's preview.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// Why the camera cannot scan, by its reason.
  ///
  /// In en, this message translates to:
  /// **'{problem, select, denied{Klaku Connect may not use the camera. Allow it in the phone’s settings, or paste the invitation.} unsupported{This device has no camera to scan with. Paste the invitation.} other{The camera did not start. Paste the invitation instead.}}'**
  String cameraProblem(String problem);

  /// The pairing screen's title. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'pair'**
  String get pair;

  /// How to let another device pair with this one.
  ///
  /// In en, this message translates to:
  /// **'Show this to the other device, or send it the text under it.'**
  String get showThis;

  /// Screen reader label of this device's invitation, as a code.
  ///
  /// In en, this message translates to:
  /// **'This device’s invitation'**
  String get invitation;

  /// Button that copies the invitation.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// Told once the invitation is copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// While the invitation is made.
  ///
  /// In en, this message translates to:
  /// **'Making an invitation'**
  String get makingInvitation;

  /// The field for another device's invitation.
  ///
  /// In en, this message translates to:
  /// **'Pair with another device'**
  String get pairWithAnother;

  /// Under the invitation field, with no camera.
  ///
  /// In en, this message translates to:
  /// **'Paste the invitation it shows.'**
  String get pasteInvitation;

  /// Under the invitation field, with a camera.
  ///
  /// In en, this message translates to:
  /// **'Paste the invitation it shows, or scan its code.'**
  String get pasteOrScan;

  /// Placeholder of the invitation field.
  ///
  /// In en, this message translates to:
  /// **'Its invitation'**
  String get itsInvitation;

  /// While pairing.
  ///
  /// In en, this message translates to:
  /// **'Pairing…'**
  String get pairing;

  /// Button that pairs with the invitation typed.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get pairButton;

  /// Button that opens the camera.
  ///
  /// In en, this message translates to:
  /// **'Scan its code'**
  String get scanCode;
}

class _ConnectStringsDelegate extends LocalizationsDelegate<ConnectStrings> {
  const _ConnectStringsDelegate();

  @override
  Future<ConnectStrings> load(Locale locale) {
    return SynchronousFuture<ConnectStrings>(lookupConnectStrings(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_ConnectStringsDelegate old) => false;
}

ConnectStrings lookupConnectStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return ConnectStringsDe();
    case 'en':
      return ConnectStringsEn();
  }

  throw FlutterError(
    'ConnectStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

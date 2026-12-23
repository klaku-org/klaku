import 'package:flutter/widgets.dart';

import '../domain/ping.dart';
import '../l10n/generated/connect_strings.dart';

export '../l10n/generated/connect_strings.dart' show ConnectStrings;

/// The app's words in [context]'s language, English where the app gave none,
/// as a story in the Widgetbook does.
ConnectStrings stringsOf(BuildContext context) =>
    ConnectStrings.of(context) ?? lookupConnectStrings(const Locale('en'));

/// A paired device's status, as a row and its page show it: whether it is
/// online, and how its last ping went.
String deviceStatus(ConnectStrings strings, {required bool online, PingResult? ping}) => [
  online ? strings.online : strings.offline,
  switch (ping) {
    null => null,
    final Pinged pinged => strings.pinged(pinged.milliseconds, '${pinged.direct}'),
    NoAnswer() => strings.noAnswer,
  },
].nonNulls.join(' · ');

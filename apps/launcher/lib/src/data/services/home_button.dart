import 'dart:async';

import 'package:flutter/services.dart';

/// Presses of the phone's Home button while the launcher is already home,
/// which a home screen answers by going back to its start.
abstract interface class HomeButton {
  Stream<void> get presses;
}

/// Android's Home button, which `MainActivity` hears as a new intent and
/// passes on over a channel.
class AndroidHomeButton implements HomeButton {
  AndroidHomeButton({MethodChannel? channel}) : _channel = channel ?? const MethodChannel('org.klaku.launcher/home');

  final MethodChannel _channel;

  @override
  Stream<void> get presses {
    // One listener, the home screen's; the channel has room for one handler.
    late final StreamController<void> presses;
    presses = StreamController<void>(
      onListen: () => _channel.setMethodCallHandler((call) async {
        if (call.method == 'pressed') presses.add(null);
      }),
      onCancel: () => _channel.setMethodCallHandler(null),
    );
    return presses.stream;
  }
}

/// No Home button to hear: the desktop, tests.
class NoHomeButton implements HomeButton {
  const NoHomeButton();

  @override
  Stream<void> get presses => const Stream.empty();
}

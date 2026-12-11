import 'dart:async';

import 'package:flutter/services.dart';

/// Where the keyboard stands with the system: turned on in its settings,
/// and chosen as the one to type with.
enum SetupStep { off, on, chosen }

/// Setting the keyboard up, which only the system's own screens can do.
abstract interface class KeyboardSetup {
  Future<SetupStep> step();

  /// An event whenever the step may have changed: the app back in front,
  /// the system's list of keyboards closed.
  Stream<void> get changes;

  /// Opens the system's list of keyboards, to turn this one on.
  Future<void> turnOn();

  /// Asks which keyboard to type with.
  Future<void> choose();
}

/// Android's input method settings, over a channel to `MainActivity`.
class AndroidKeyboardSetup implements KeyboardSetup {
  AndroidKeyboardSetup({MethodChannel? channel}) : _channel = channel ?? const MethodChannel('org.klaku.keyboard/setup') {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'changed') _changes.add(null);
    });
  }

  final MethodChannel _channel;
  final _changes = StreamController<void>.broadcast();

  @override
  Future<SetupStep> step() async => SetupStep.values.byName(await _channel.invokeMethod<String>('step') ?? 'off');

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<void> turnOn() => _channel.invokeMethod('turnOn');

  @override
  Future<void> choose() => _channel.invokeMethod('choose');
}

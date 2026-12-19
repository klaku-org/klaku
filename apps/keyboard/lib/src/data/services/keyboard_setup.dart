import 'dart:async';

import 'package:flutter/services.dart';

import '../../domain/setup_step.dart';

export '../../domain/setup_step.dart';

/// Enabling and selecting the keyboard, which only the system's own settings
/// screens can do.
abstract interface class KeyboardSetup {
  Future<SetupStep> step();

  /// Emits whenever the setup step may have changed: when the app returns to
  /// the foreground, or the system's keyboard picker closes.
  Stream<void> get changes;

  /// Opens the system's list of keyboards so the user can enable this one.
  Future<void> turnOn();

  /// Opens the system picker for which keyboard to type with.
  Future<void> choose();
}

/// Android's input method settings, reached over a channel to `MainActivity`.
class AndroidKeyboardSetup implements KeyboardSetup {
  AndroidKeyboardSetup({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('org.klaku.keyboard/setup') {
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

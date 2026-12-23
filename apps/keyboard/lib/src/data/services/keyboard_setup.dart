import 'dart:async';

import '../../domain/setup_step.dart';
import 'keyboard.g.dart';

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

/// Android's input method settings, reached through `MainActivity`.
class AndroidKeyboardSetup implements KeyboardSetup, SetupFlutterApi {
  AndroidKeyboardSetup({SetupHostApi? host}) : _host = host ?? SetupHostApi() {
    SetupFlutterApi.setUp(this);
  }

  final SetupHostApi _host;
  final _changes = StreamController<void>.broadcast();

  @override
  void changed() => _changes.add(null);

  @override
  Future<SetupStep> step() async => SetupStep.values.byName(await _host.step());

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<void> turnOn() => _host.turnOn();

  @override
  Future<void> choose() => _host.choose();
}

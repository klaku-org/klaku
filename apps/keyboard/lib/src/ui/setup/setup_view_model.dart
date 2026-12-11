import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/services/keyboard_setup.dart';

/// Setting the keyboard up: how far it is, read again whenever the app
/// comes back from the system's screens.
class SetupViewModel extends ChangeNotifier {
  SetupViewModel(this._setup) {
    _changes = _setup.changes.listen((_) => refresh());
  }

  final KeyboardSetup _setup;
  late final StreamSubscription<void> _changes;

  SetupStep? get step => _step;
  SetupStep? _step;

  Future<void> refresh() async {
    final step = await _setup.step();
    if (step == _step) return;
    _step = step;
    notifyListeners();
  }

  Future<void> turnOn() => _setup.turnOn();

  Future<void> choose() => _setup.choose();

  @override
  void dispose() {
    _changes.cancel();
    super.dispose();
  }
}

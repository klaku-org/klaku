import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/personal_words_store.dart';
import '../../data/repositories/settings_store.dart';
import '../../data/services/keyboard_setup.dart';
import '../../domain/personal_words.dart';

/// Setting the keyboard up, its settings, and the words it has learned:
/// how far it is, and the words, read again whenever the app comes back
/// from the system's screens, or from typing elsewhere.
class SetupViewModel extends ChangeNotifier {
  SetupViewModel(this._setup, this.words, this.settings) {
    _changes = _setup.changes.listen((_) => refresh());
  }

  final KeyboardSetup _setup;
  final PersonalWordsStore words;
  final SettingsStore settings;
  late final StreamSubscription<void> _changes;

  SetupStep? get step => _step;
  SetupStep? _step;

  Future<void> refresh() async {
    unawaited(words.load());
    unawaited(settings.load());
    final step = await _setup.step();
    if (step == _step) return;
    _step = step;
    notifyListeners();
  }

  Future<void> turnOn() => _setup.turnOn();

  Future<void> choose() => _setup.choose();

  /// Adds [word], typed by hand, if it is one: whether it was.
  bool add(String word) {
    final trimmed = word.trim();
    if (!isLearnable(trimmed)) return false;
    words.add(trimmed);
    return true;
  }

  void forget(String word) => words.forget(word);

  void setAutocorrect(bool on) => settings.autocorrect = on;

  @override
  void dispose() {
    _changes.cancel();
    super.dispose();
  }
}

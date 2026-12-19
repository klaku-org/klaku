import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/personal_words_store.dart';
import '../../data/repositories/settings_store.dart';
import '../../data/services/keyboard_setup.dart';
import '../../domain/personal_words.dart';

/// The app's state: setup progress, settings and learned words. Reloaded
/// whenever the app returns from the system's screens or from typing in another
/// app.
class AppViewModel extends ChangeNotifier {
  AppViewModel(this._setup, this.words, this.settings) {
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

  /// Adds [word], typed by the user, if it's learnable. Returns whether it was
  /// added.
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

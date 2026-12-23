import 'dart:async';

import 'package:klaku_app/klaku_app.dart';

import '../../data/repositories/keyboard_prefs.dart';
import '../../data/repositories/personal_words_store.dart';
import '../../data/services/keyboard_setup.dart';
import '../../domain/personal_words.dart';
import '../strings.dart';

/// The app's state: setup progress, settings and learned words. Reloaded
/// whenever the app returns from the system's screens or from typing in another
/// app. Its listeners hear when any of them changes.
class AppViewModel extends KViewModel<Never> {
  AppViewModel(this._setup, this.words, this.settings) {
    _changes = _setup.changes.listen((_) => refresh());
    settings.watch(KeyboardPrefs.autocorrect).addListener(notifyListeners);
    words.addListener(notifyListeners);
  }

  final KeyboardSetup _setup;
  final PersonalWordsStore words;
  final Prefs settings;
  late final StreamSubscription<void> _changes;

  SetupStep? get step => _step;

  /// See [KeyboardPrefs.autocorrect].
  bool get autocorrect => settings.get(KeyboardPrefs.autocorrect);
  SetupStep? _step;

  @override
  Future<void> start() => refresh();

  Future<void> refresh() async {
    unawaited(words.load());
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

  void setAutocorrect(bool on) => settings.set(KeyboardPrefs.autocorrect, on);

  static const _word = StringArg('word', 'A word, as it is typed.');

  @override
  List<AppCommand> get commands => [
    AppCommand(
      id: 'words',
      description: 'The words the keyboard has learned from typing, which it suggests.',
      label: (context) => stringsOf(context).words,
      effect: CommandEffect.read,
      result: const {
        'type': 'array',
        'items': {'type': 'string'},
      },
      run: (_) => words.words.learned,
    ),
    AppCommand(
      id: 'learn',
      description: 'Teaches the keyboard a word, to suggest it from then on.',
      label: (context) => stringsOf(context).add,
      effect: CommandEffect.change,
      arguments: const [_word],
      run: (args) {
        if (!add(args(_word))) throw const CommandError('Not a word the keyboard can learn');
        return null;
      },
    ),
    AppCommand(
      id: 'forget',
      description: 'Forgets a learned word, so it is no longer suggested.',
      label: (context) => stringsOf(context).forget,
      effect: CommandEffect.change,
      arguments: const [_word],
      run: (args) => forget(args(_word)),
    ),
  ];

  @override
  void dispose() {
    _changes.cancel();
    settings.watch(KeyboardPrefs.autocorrect).removeListener(notifyListeners);
    words.removeListener(notifyListeners);
    super.dispose();
  }
}

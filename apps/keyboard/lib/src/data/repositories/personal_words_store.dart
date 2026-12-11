import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/personal_words.dart';
import '../services/personal_words_file.dart';

/// The words learned from the person typing, kept in their file at each
/// change. The keyboard and the app each have one over the same file, and
/// read it again when the other may have changed it.
class PersonalWordsStore extends ChangeNotifier {
  PersonalWordsStore(this._file);

  final PersonalWordsFile _file;

  PersonalWords get words => _words;
  PersonalWords _words = const PersonalWords();

  /// Writes one after another, so the last change is the one kept.
  Future<void> _saving = Future.value();

  StreamSubscription<void>? _watching;

  /// Reads the file again whenever it changes, for a list on screen while
  /// the keyboard learns.
  void watch() => _watching ??= _file.changes.listen((_) => load());

  @override
  void dispose() {
    _watching?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    await _saving;
    _words = await _file.read();
    notifyListeners();
  }

  /// [word] typed to its end: see [PersonalWords.typed].
  void typed(String word, {bool atStart = false}) => _change(_words.typed(word, atStart: atStart));

  void add(String word) => _change(_words.add(word));

  void forget(String word) => _change(_words.forget(word));

  void _change(PersonalWords words) {
    _words = words;
    notifyListeners();
    _saving = _saving.then((_) => _file.write(words));
  }

  /// Done once every change is written.
  Future<void> get saved => _saving;
}

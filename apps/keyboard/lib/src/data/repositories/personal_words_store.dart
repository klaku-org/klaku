import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:klaku_app/klaku_app.dart' show JsonFile;

import '../../domain/personal_words.dart';

/// The words learned from the user's typing, saved to their file on every
/// change. The keyboard and the app each have a store over the same file, and
/// reload it when the other may have changed it.
class PersonalWordsStore extends ChangeNotifier {
  PersonalWordsStore(this._file);

  final JsonFile _file;

  PersonalWords get words => _words;
  PersonalWords _words = const PersonalWords();

  /// Serializes writes, so the last change is the one that's kept.
  Future<void> _saving = Future.value();

  StreamSubscription<void>? _watching;
  var _disposed = false;

  /// Reloads the file whenever it changes, so a list on screen updates while
  /// the keyboard learns.
  void watch() => _watching ??= _file.changes.listen((_) => load());

  @override
  void dispose() {
    _disposed = true;
    _watching?.cancel();
    super.dispose();
  }

  /// Reads the file again. A read that finishes after [dispose] is dropped.
  Future<void> load() async {
    await _saving;
    final words = PersonalWords.fromJson(await _file.read());
    if (_disposed) return;
    _words = words;
    notifyListeners();
  }

  /// Records that [word] was typed again. See [PersonalWords.used].
  void used(String word, {bool atStart = false}) => _change(_words.used(word, atStart: atStart));

  void add(String word) => _change(_words.add(word));

  void forget(String word) => _change(_words.forget(word));

  void _change(PersonalWords words) {
    _words = words;
    notifyListeners();
    _saving = _saving.then((_) => _file.write(words.toJson()));
  }

  /// Completes once every pending change has been written.
  Future<void> get saved => _saving;
}

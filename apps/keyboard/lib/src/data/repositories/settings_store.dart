import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:klaku_app/klaku_app.dart' show JsonFile;

/// The keyboard's settings, saved to their file on every change: currently just
/// whether autocorrect is on. The app changes them; the keyboard reloads them
/// for each new field.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._file);

  final JsonFile _file;

  /// Whether an unknown word is corrected to the word clearly intended when
  /// it's finished. On by default.
  bool get autocorrect => _autocorrect;
  bool _autocorrect = true;

  Future<void> _saving = Future.value();

  Future<void> load() async {
    await _saving;
    final json = await _file.read();
    _autocorrect = json is Map && json['autocorrect'] is bool ? json['autocorrect'] as bool : true;
    notifyListeners();
  }

  set autocorrect(bool on) {
    _autocorrect = on;
    notifyListeners();
    _saving = _saving.then((_) => _file.write({'autocorrect': on}));
  }

  /// Completes once every pending change has been written.
  Future<void> get saved => _saving;
}

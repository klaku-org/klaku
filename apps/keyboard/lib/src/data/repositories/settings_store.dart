import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:klaku_app/klaku_app.dart' show JsonFile;

/// The keyboard's settings, kept in their file at each change: whether it
/// corrects a word as it is ended. The app sets them; the keyboard reads
/// them again at each field.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._file);

  final JsonFile _file;

  /// Whether a word not known is corrected to the one surely meant, as it
  /// is ended: on unless turned off.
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

  /// Done once every change is written.
  Future<void> get saved => _saving;
}

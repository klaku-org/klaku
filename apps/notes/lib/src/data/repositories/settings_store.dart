import 'package:flutter/foundation.dart';

import '../../domain/note_color.dart';
import '../../domain/settings.dart';
import '../services/settings_file.dart';

/// The running app's settings: changes are made here, saved immediately, and
/// broadcast, so every open window picks them up at once.
class SettingsStore extends ChangeNotifier {
  SettingsStore._(this._file, this._settings);

  /// Settings that are never saved, for when nothing should be written.
  SettingsStore.memory([Settings settings = const Settings()]) : this._(null, settings);

  final SettingsFile? _file;
  Settings _settings;

  static Future<SettingsStore> open(SettingsFile file) async => SettingsStore._(file, await file.read());

  Settings get settings => _settings;

  Future<void> setDefaultColor(NoteColor color) => _set(_settings.copyWith(defaultColor: color));

  Future<void> setTextSize(TextSize size) => _set(_settings.copyWith(textSize: size));

  /// Takes effect the next time the app starts; see `NotesAppViewModel`.
  Future<void> setNotesDir(String path) => _set(_settings.copyWith(notesDir: path));

  Future<void> _set(Settings settings) async {
    if (settings == _settings) return;
    _settings = settings;
    notifyListeners();
    await _file?.write(settings);
  }
}

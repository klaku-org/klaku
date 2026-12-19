import 'package:flutter/foundation.dart';

import '../../data/repositories/settings_store.dart';
import '../../data/services/autostart.dart';
import '../../domain/note_color.dart';
import '../../domain/settings.dart';

/// The settings window's view of the settings: the current values, and methods
/// to change each.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({required this._settings, this._autostart, required this.notesFolder, this._changeNotesFolder}) {
    _settings.addListener(notifyListeners);
  }

  final SettingsStore _settings;

  /// The login entry, where supported (not on a phone).
  final Autostart? _autostart;

  /// Moves the notes to another folder. Null in the web demo, where they can't
  /// be moved.
  final Future<void> Function(String path)? _changeNotesFolder;

  /// The current notes folder.
  final String notesFolder;

  Settings get settings => _settings.settings;

  bool get canChangeNotesFolder => _changeNotesFolder != null;

  /// Restarts the app over the notes in the folder at [path]; see
  /// `NotesAppViewModel`.
  Future<void> changeNotesFolder(String path) async => _changeNotesFolder?.call(path);

  void setDefaultColor(NoteColor color) => _settings.setDefaultColor(color);

  void setTextSize(TextSize size) => _settings.setTextSize(size);

  bool get canStartAtLogin => _autostart != null;

  bool get startsAtLogin => _autostart?.isEnabled ?? false;

  /// Turns starting at login on or off. If the entry can't be written, nothing
  /// changes, and the switch reflects that.
  Future<void> setStartsAtLogin(bool on) async {
    await _autostart?.setEnabled(on);
    notifyListeners();
  }

  @override
  void dispose() {
    _settings.removeListener(notifyListeners);
    super.dispose();
  }
}

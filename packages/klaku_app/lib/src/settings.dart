import 'dart:async';

import 'package:flutter/foundation.dart';

import 'settings_none.dart' if (dart.library.io) 'settings_io.dart' as impl;

/// Klaku's own settings, shared by every Klaku app: how the user wants Klaku to
/// look beyond what the system says. Stored in `klaku/settings.json` in the
/// config folder: `~/.config` on Linux, the app's private folder on Android.
@immutable
class KlakuSettings {
  const KlakuSettings({this.transparency = true});

  /// Whether surfaces may be frosted, with the wallpaper showing through. Maps
  /// to the design system's `KTransparency`.
  final bool transparency;

  static const defaults = KlakuSettings();

  KlakuSettings copyWith({bool? transparency}) => KlakuSettings(transparency: transparency ?? this.transparency);

  /// Parses settings leniently: anything missing or invalid takes its default.
  factory KlakuSettings.fromJson(Map<String, Object?> json) =>
      KlakuSettings(transparency: json['transparency'] is bool ? json['transparency']! as bool : true);

  Map<String, Object?> toJson() => {'transparency': transparency};

  @override
  bool operator ==(Object other) => other is KlakuSettings && other.transparency == transparency;

  @override
  int get hashCode => transparency.hashCode;

  @override
  String toString() => 'KlakuSettings(transparency: $transparency)';
}

/// Where [KlakuSettings] are stored: a file on the platform, or memory in
/// tests.
abstract interface class SettingsSource {
  /// The current settings, then each change, whether made by this app or
  /// another.
  Stream<KlakuSettings> watch();

  /// Saves [settings] for every Klaku app.
  Future<void> write(KlakuSettings settings);

  /// The platform's settings source. One instance per process, so this app's
  /// writes reach its own [KlakuApp] immediately.
  static SettingsSource platform() => _platform ??= impl.platformSettings();
  static SettingsSource? _platform;
}

/// Settings kept in memory, for the web, tests, and anywhere without a settings
/// file.
class MemorySettings implements SettingsSource {
  MemorySettings([this._current = KlakuSettings.defaults]);

  KlakuSettings _current;
  final _changes = StreamController<KlakuSettings>.broadcast();

  @override
  Stream<KlakuSettings> watch() async* {
    yield _current;
    yield* _changes.stream;
  }

  @override
  Future<void> write(KlakuSettings settings) async {
    _current = settings;
    _changes.add(settings);
  }
}

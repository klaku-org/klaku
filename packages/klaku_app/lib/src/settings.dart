import 'dart:async';

import 'package:flutter/foundation.dart';

import 'settings_none.dart' if (dart.library.io) 'settings_io.dart' as impl;

/// Klaku's own settings, the same for every Klaku app: how the person wants
/// Klaku to look, beyond what the system says. Kept in `klaku/settings.json`
/// in the config folder: `~/.config` on Linux, the app's own on Android.
@immutable
class KlakuSettings {
  const KlakuSettings({this.transparency = true});

  /// Whether surfaces may be frosted, the wallpaper showing through: the
  /// design system's `KTransparency`.
  final bool transparency;

  static const defaults = KlakuSettings();

  KlakuSettings copyWith({bool? transparency}) => KlakuSettings(transparency: transparency ?? this.transparency);

  /// Read leniently: what is missing or cannot be read is its default.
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

/// Where [KlakuSettings] are kept: the platform's file, or a test's memory.
abstract interface class SettingsSource {
  /// The settings now, and each time they change, by this app or another.
  Stream<KlakuSettings> watch();

  /// Keeps [settings], for every Klaku app.
  Future<void> write(KlakuSettings settings);

  /// This platform's: one a process, so what this app writes reaches its
  /// own [KlakuApp] at once.
  static SettingsSource platform() => _platform ??= impl.platformSettings();
  static SettingsSource? _platform;
}

/// Settings kept in memory: the web, tests, and anywhere with no file.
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

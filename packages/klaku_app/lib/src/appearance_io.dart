import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'appearance.dart';

/// The XDG desktop portal on Linux, or the system palette on Android. Nothing
/// on other platforms, or under `flutter test`, which must not read the
/// appearance of the desktop it runs on.
AppearanceSource platformSource() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return const _None();
  if (Platform.isLinux) return PortalAppearance();
  if (Platform.isAndroid) return const AndroidAppearance();
  return const _None();
}

class _None implements AppearanceSource {
  const _None();

  @override
  Stream<SystemAppearance> watch() => const Stream.empty();
}

/// The XDG desktop portal's `org.freedesktop.appearance` settings, read over
/// the session bus and updated as they change. Works on any desktop with a
/// portal (GNOME, KDE, …); without one, reports nothing.
class PortalAppearance implements AppearanceSource {
  PortalAppearance({DBusClient Function()? connect}) : _connect = connect ?? DBusClient.session;

  final DBusClient Function() _connect;

  static const _namespace = 'org.freedesktop.appearance';
  static const _settings = 'org.freedesktop.portal.Settings';

  @override
  Stream<SystemAppearance> watch() {
    late final StreamController<SystemAppearance> out;
    DBusClient? client;
    StreamSubscription<DBusSignal>? changes;
    var current = SystemAppearance.none;

    void update({Color? accent, bool? highContrast, bool clearAccent = false}) {
      current = SystemAppearance(
        accent: clearAccent ? null : accent ?? current.accent,
        highContrast: highContrast ?? current.highContrast,
      );
      if (!out.isClosed) out.add(current);
    }

    Future<void> start() async {
      try {
        client = _connect();
        final portal = DBusRemoteObject(
          client!,
          name: 'org.freedesktop.portal.Desktop',
          path: DBusObjectPath('/org/freedesktop/portal/desktop'),
        );
        Future<DBusValue?> read(String key) async {
          try {
            final reply = await portal.callMethod(_settings, 'ReadOne', [
              const DBusString(_namespace),
              DBusString(key),
            ]);
            return reply.values.first.asVariant();
          } on DBusMethodResponseException {
            return null;
          }
        }

        final accent = accentOf(await read('accent-color'));
        final contrast = await read('contrast');
        current = SystemAppearance(accent: accent, highContrast: highContrastOf(contrast));
        if (!out.isClosed) out.add(current);

        changes = DBusRemoteObjectSignalStream(object: portal, interface: _settings, name: 'SettingChanged').listen((
          signal,
        ) {
          if (signal.values.length < 3 || signal.values[0].asString() != _namespace) return;
          final value = signal.values[2].asVariant();
          switch (signal.values[1].asString()) {
            case 'accent-color':
              final accent = accentOf(value);
              update(accent: accent, clearAccent: accent == null);
            case 'contrast':
              update(highContrast: highContrastOf(value));
          }
        });
      } catch (_) {
        // No session bus, or no portal: the system says nothing.
      }
    }

    out = StreamController<SystemAppearance>(
      onListen: start,
      onCancel: () async {
        await changes?.cancel();
        await client?.close();
      },
    );
    return out.stream;
  }

  /// Parses the portal's accent, an `(ddd)` struct of sRGB channels from 0 to
  /// 1. Returns null if unset, which the portal signals with values out of that
  /// range.
  static Color? accentOf(DBusValue? value) {
    if (value is! DBusStruct || value.children.length != 3) return null;
    final channels = [for (final c in value.children) c is DBusDouble ? c.value : -1.0];
    if (channels.any((c) => c < 0 || c > 1)) return null;
    return Color.from(alpha: 1, red: channels[0], green: channels[1], blue: channels[2]);
  }

  /// Parses the portal's contrast setting, where 1 means high contrast.
  static bool highContrastOf(DBusValue? value) => value is DBusUint32 && value.value == 1;
}

/// The Android system palette's accent (Android 12 and later), read through the
/// app's plugin. Read again each time the app returns to the foreground, since
/// the user may have changed it in the meantime.
class AndroidAppearance implements AppearanceSource {
  const AndroidAppearance();

  static const _channel = MethodChannel('org.klaku.app/appearance');

  @override
  Stream<SystemAppearance> watch() {
    late final StreamController<SystemAppearance> out;
    AppLifecycleListener? lifecycle;
    Future<void> read() async {
      try {
        final argb = await _channel.invokeMethod<int>('accent');
        if (!out.isClosed) out.add(SystemAppearance(accent: argb == null ? null : Color(argb)));
      } on MissingPluginException {
        // An engine without the plugin, as the keyboard's own may be.
      } on PlatformException {
        // An older Android, with no palette.
      }
    }

    out = StreamController<SystemAppearance>(
      onListen: () {
        lifecycle = AppLifecycleListener(onResume: read);
        read();
      },
      onCancel: () => lifecycle?.dispose(),
    );
    return out.stream;
  }
}

import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'appearance.dart';

/// Linux's (the XDG desktop portal) or Android's; nothing elsewhere, or
/// under `flutter test`, which must not reach the desktop it runs on.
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
/// the session bus and followed as they change: GNOME's, KDE's, any
/// desktop's that has a portal. Without one, nothing.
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

  /// The portal's accent, `(ddd)` sRGB from 0 to 1; null where unset, which
  /// it says by a value out of that range.
  static Color? accentOf(DBusValue? value) {
    if (value is! DBusStruct || value.children.length != 3) return null;
    final channels = [for (final c in value.children) c is DBusDouble ? c.value : -1.0];
    if (channels.any((c) => c < 0 || c > 1)) return null;
    return Color.from(alpha: 1, red: channels[0], green: channels[1], blue: channels[2]);
  }

  /// The portal's contrast: 1 is high.
  static bool highContrastOf(DBusValue? value) => value is DBusUint32 && value.value == 1;
}

/// Android's accent: the system palette's (Android 12 on), from the
/// app's plugin; read again whenever the app comes back to the front, as
/// the person may have changed it meanwhile.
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

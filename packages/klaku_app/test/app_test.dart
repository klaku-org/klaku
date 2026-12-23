import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_app/src/appearance_io.dart';
import 'package:klaku_app/src/settings_io.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// An appearance source whose values a test sets.
class FakeAppearance implements AppearanceSource {
  final _out = StreamController<SystemAppearance>.broadcast();

  void set(SystemAppearance appearance) => _out.add(appearance);

  @override
  Stream<SystemAppearance> watch() => _out.stream;
}

/// A fake XDG portal Settings service that answers as GNOME's does: an accent
/// and a contrast, with change signals.
class FakePortal extends DBusObject {
  FakePortal() : super(DBusObjectPath('/org/freedesktop/portal/desktop'));

  DBusValue accent = DBusStruct(const [DBusDouble(0.8), DBusDouble(0.2), DBusDouble(0.4)]);
  DBusValue contrast = const DBusUint32(0);

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.interface == 'org.freedesktop.portal.Settings' && call.name == 'ReadOne') {
      final value = switch (call.values[1].asString()) {
        'accent-color' => accent,
        'contrast' => contrast,
        _ => null,
      };
      if (value == null) return DBusMethodErrorResponse('org.freedesktop.portal.Error.NotFound');
      return DBusMethodSuccessResponse([DBusVariant(value)]);
    }
    return DBusMethodErrorResponse.unknownMethod();
  }

  Future<void> change(String key, DBusValue value) => emitSignal('org.freedesktop.portal.Settings', 'SettingChanged', [
    const DBusString('org.freedesktop.appearance'),
    DBusString(key),
    DBusVariant(value),
  ]);
}

void main() {
  testWidgets('the system\'s accent and contrast reach the theme, and follow it', (tester) async {
    final system = FakeAppearance();
    late KlakuThemeData theme;
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        themeMode: KThemeMode.light,
        platform: KlakuPlatform.memory('test', appearance: system),
        home: Builder(
          builder: (context) {
            theme = KlakuTheme.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(theme.scheme.accent, isNull, reason: 'Klaku blue until the system says otherwise');

    system.set(const SystemAppearance(accent: Color(0xFF9141AC), highContrast: true));
    await tester.pumpAndSettle();
    expect(theme.scheme.accent, const Color(0xFF9141AC));
    expect(theme.scheme.contrast, KContrast.high);
    expect(theme.colors.accentInk, isNot(KColors.light.accentInk), reason: 'the accent\'s own text colour');
  });

  testWidgets('an accent the app was given is over the system\'s', (tester) async {
    final system = FakeAppearance();
    late KlakuThemeData theme;
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        accent: const Color(0xFF2E7D32),
        platform: KlakuPlatform.memory('test', appearance: system),
        home: Builder(
          builder: (context) {
            theme = KlakuTheme.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    system.set(const SystemAppearance(accent: Color(0xFF9141AC)));
    await tester.pumpAndSettle();
    expect(theme.scheme.accent, const Color(0xFF2E7D32));
  });

  group('the XDG portal', () {
    late Directory dir;
    late DBusServer server;
    late DBusClient portalSide;
    late FakePortal portal;
    late DBusAddress address;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('klaku_app_portal');
      server = DBusServer();
      address = await server.listenAddress(DBusAddress.unix(dir: dir));
      portalSide = DBusClient(address);
      await portalSide.requestName('org.freedesktop.portal.Desktop');
      portal = FakePortal();
      await portalSide.registerObject(portal);
    });

    tearDown(() async {
      await portalSide.close();
      await server.close();
      await dir.delete(recursive: true);
    });

    test('is read for the accent and contrast, and followed as they change', () async {
      final seen = <SystemAppearance>[];
      final watching = PortalAppearance(connect: () => DBusClient(address)).watch().listen(seen.add);
      addTearDown(watching.cancel);
      await pumpEventQueue(times: 50);
      expect(seen.last.accent, Color.from(alpha: 1, red: 0.8, green: 0.2, blue: 0.4));
      expect(seen.last.highContrast, isFalse);

      await portal.change('contrast', const DBusUint32(1));
      await pumpEventQueue(times: 50);
      expect(seen.last.highContrast, isTrue);
      expect(seen.last.accent, isNotNull, reason: 'the accent kept');

      // Out of range: the person has unset their accent.
      await portal.change('accent-color', DBusStruct(const [DBusDouble(-1), DBusDouble(-1), DBusDouble(-1)]));
      await pumpEventQueue(times: 50);
      expect(seen.last.accent, isNull);
    });

    test('says nothing where there is no portal', () async {
      await portalSide.releaseName('org.freedesktop.portal.Desktop');
      final seen = <SystemAppearance>[];
      final watching = PortalAppearance(connect: () => DBusClient(address)).watch().listen(seen.add);
      addTearDown(watching.cancel);
      await pumpEventQueue(times: 50);
      expect(seen.where((a) => a.accent != null || a.highContrast), isEmpty);
    });
  });

  testWidgets('Klaku\'s settings say whether surfaces may be frosted, followed as they change', (tester) async {
    final settings = MemorySettings();
    late bool transparency;
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        platform: KlakuPlatform.memory('test', settings: settings),
        home: Builder(
          builder: (context) {
            transparency = KTransparency.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    expect(transparency, isTrue, reason: 'on until the person turns it off');

    await settings.write(const KlakuSettings(transparency: false));
    await tester.pump();
    expect(transparency, isFalse);
  });

  group('the settings file', () {
    late Directory config;
    late File file;
    setUp(() {
      config = Directory.systemTemp.createTempSync('klaku_settings');
      file = File('${config.path}/klaku/settings.json');
    });
    tearDown(() => config.deleteSync(recursive: true));

    test('is the defaults where it is missing or broken', () async {
      expect(await FileSettings(() async => config.path).watch().first, KlakuSettings.defaults);
      file
        ..createSync(recursive: true)
        ..writeAsStringSync('{"transparency": "no"');
      expect(await FileSettings(() async => config.path).watch().first, KlakuSettings.defaults);
    });

    test('is written for every app, keeping what it does not know, and followed as another changes it', () async {
      file
        ..createSync(recursive: true)
        ..writeAsStringSync('{"later": 1}');
      final ours = FileSettings(() async => config.path);
      final seen = <KlakuSettings>[];
      final watching = ours.watch().listen(seen.add);
      await pumpEventQueue();
      await ours.write(const KlakuSettings(transparency: false));
      expect(jsonDecode(file.readAsStringSync()), {'later': 1, 'transparency': false});
      expect(seen, [KlakuSettings.defaults, const KlakuSettings(transparency: false)]);

      // Another app turns it back on.
      file.writeAsStringSync('{"later": 1, "transparency": true}');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(seen.last, KlakuSettings.defaults);
      await watching.cancel();
    });
  });
}

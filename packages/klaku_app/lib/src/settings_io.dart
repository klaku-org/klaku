import 'dart:async';
import 'dart:io';

import 'package:file/local.dart';
import 'package:flutter/services.dart';

import 'json_file.dart';
import 'settings.dart';

/// A settings file on Linux and Android; memory elsewhere, and under `flutter
/// test`, which must not touch the settings of the desktop it runs on.
SettingsSource platformSettings() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return MemorySettings();
  if (Platform.isLinux) {
    final config = configHome(Platform.environment);
    return FileSettings(() async => config);
  }
  if (Platform.isAndroid) return FileSettings(_androidConfig);
  return MemorySettings();
}

/// The app's private config folder on Android, from the plugin. Apps can't read
/// each other's folders there, so each app keeps its own copy.
Future<String?> _androidConfig() async {
  try {
    return await const MethodChannel('org.klaku.app/appearance').invokeMethod<String>('configDir');
  } on MissingPluginException {
    // An engine without the plugin, as the keyboard's own may be.
    return null;
  }
}

/// [KlakuSettings] stored in `klaku/settings.json` under the folder [config]
/// returns, and updated as any app changes them.
///
/// Reads are lenient: a missing or malformed file gives the defaults, and keys
/// this version doesn't know are preserved for versions that do.
class FileSettings implements SettingsSource {
  FileSettings(this.config);

  /// Returns the config folder, or null if there is none, in which case the
  /// defaults apply.
  final Future<String?> Function() config;

  final _written = StreamController<KlakuSettings>.broadcast();

  Future<JsonFile?> _file() async {
    final dir = await config();
    return dir == null ? null : JsonFile(const LocalFileSystem().file('$dir/klaku/settings.json'));
  }

  @override
  Stream<KlakuSettings> watch() {
    late final StreamController<KlakuSettings> out;
    StreamSubscription<void>? changes;
    StreamSubscription<KlakuSettings>? written;
    KlakuSettings? last;
    var cancelled = false;

    void emit(KlakuSettings settings) {
      if (settings == last || out.isClosed) return;
      last = settings;
      out.add(settings);
    }

    Future<void> start() async {
      written = _written.stream.listen(emit);
      final file = await _file();
      if (file == null) return emit(KlakuSettings.defaults);
      emit(KlakuSettings.fromJson(await file.readMap()));
      if (cancelled) return;
      // A folder that cannot be watched is an error on the stream, ignored:
      // what this app writes still shows.
      changes = file.changes.listen(
        (_) async => emit(KlakuSettings.fromJson(await file.readMap())),
        onError: (Object _) {},
      );
    }

    out = StreamController<KlakuSettings>(
      onListen: start,
      onCancel: () async {
        cancelled = true;
        await changes?.cancel();
        await written?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Future<void> write(KlakuSettings settings) async {
    _written.add(settings);
    final file = await _file();
    if (file == null) return;
    await file.merge(settings.toJson());
  }
}

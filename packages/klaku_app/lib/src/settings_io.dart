import 'dart:async';
import 'dart:io';

import 'package:file/local.dart';
import 'package:flutter/services.dart';

import 'json_file.dart';
import 'settings.dart';

/// The file on Linux and Android; memory elsewhere, and under `flutter
/// test`, which must not reach the settings of the desktop it runs on.
SettingsSource platformSettings() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return MemorySettings();
  if (Platform.isLinux) {
    final config = configHome(Platform.environment);
    return FileSettings(() async => config);
  }
  if (Platform.isAndroid) return FileSettings(_androidConfig);
  return MemorySettings();
}

/// The app's own config folder on Android, from its plugin: the other apps'
/// are theirs, so there each keeps its own.
Future<String?> _androidConfig() async {
  try {
    return await const MethodChannel('org.klaku.app/appearance').invokeMethod<String>('configDir');
  } on MissingPluginException {
    // An engine without the plugin, as the keyboard's own may be.
    return null;
  }
}

/// [KlakuSettings] in `klaku/settings.json` under the folder [config] gives,
/// followed as any app changes them.
///
/// Read leniently: a missing or broken file is the defaults, and keys this
/// version does not know are kept for the version that does.
class FileSettings implements SettingsSource {
  FileSettings(this.config);

  /// The config folder; null where there is none, and the settings are the
  /// defaults.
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

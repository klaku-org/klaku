import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'settings.dart';

/// The file on Linux and Android; memory elsewhere, and under `flutter
/// test`, which must not reach the settings of the desktop it runs on.
SettingsSource platformSettings() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return MemorySettings();
  if (Platform.isLinux) {
    final config = Platform.environment['XDG_CONFIG_HOME'] ?? '${Platform.environment['HOME']}/.config';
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

  Future<File?> _file() async {
    final dir = await config();
    return dir == null ? null : File('$dir/klaku/settings.json');
  }

  Future<Map<String, Object?>> _json(File file) async {
    try {
      final json = jsonDecode(await file.readAsString());
      return json is Map<String, Object?> ? json : {};
    } on Exception {
      return {};
    }
  }

  @override
  Stream<KlakuSettings> watch() {
    late final StreamController<KlakuSettings> out;
    StreamSubscription<FileSystemEvent>? changes;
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
      emit(KlakuSettings.fromJson(await _json(file)));
      if (cancelled) return;
      // The folder, not the file: a write replaces the file by renaming.
      try {
        await file.parent.create(recursive: true);
        if (cancelled) return;
        changes = file.parent
            .watch()
            .where((e) => e.path == file.path)
            .listen((_) async => emit(KlakuSettings.fromJson(await _json(file))), onError: (_) {});
      } on FileSystemException {
        // A folder that cannot be watched: what this app writes still shows.
      }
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
    final json = await _json(file)
      ..addAll(settings.toJson());
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(const JsonEncoder.withIndent('  ').convert(json));
    await temp.rename(file.path);
  }
}

import 'package:flutter/services.dart';

import '../../domain/app.dart';
import 'app_source.dart';

/// The phone's apps, over a channel to `MainActivity`, which asks Android's
/// `LauncherApps` for them, their icons drawn to pictures there.
class AndroidAppSource implements AppSource {
  AndroidAppSource() : this._(const MethodChannel('org.klaku.launcher/apps'), const EventChannel('org.klaku.launcher/changes'));

  AndroidAppSource._(this._channel, this._changes);

  final MethodChannel _channel;
  final EventChannel _changes;

  @override
  Stream<void> get changes => _changes.receiveBroadcastStream();

  @override
  Future<List<LaunchableApp>> apps() async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>('apps') ?? const [];
    return [
      for (final row in rows)
        LaunchableApp(
          id: row['id']! as String,
          label: row['label']! as String,
          icon: PictureIcon(row['icon']! as Uint8List, themed: row['themed']! as bool),
        ),
    ];
  }

  @override
  Future<void> launch(LaunchableApp app) => _channel.invokeMethod<void>('launch', {'id': app.id});

  @override
  void firstFrameDrawn() => _channel.invokeMethod<void>('firstFrame');
}

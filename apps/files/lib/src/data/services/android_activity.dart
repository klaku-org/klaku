import 'dart:async';

import 'android.g.dart';

/// What Files' Android activity tells Dart, as streams: one handler answers
/// every call, for the engine it runs in.
class AndroidActivity implements ActivityApi {
  AndroidActivity._() {
    ActivityApi.setUp(this);
  }

  static final instance = AndroidActivity._();

  final _homePresses = StreamController<void>.broadcast();
  final _folders = StreamController<String>.broadcast();

  /// Home pressed with home already showing.
  Stream<void> get homePresses => _homePresses.stream;

  /// Each folder asked for with the file manager already running.
  Stream<String> get folders => _folders.stream;

  @override
  void homePressed() => _homePresses.add(null);

  @override
  void openFolder(String path) => _folders.add(path);
}

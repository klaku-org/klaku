import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/app.dart';
import '../services/app_source.dart';

/// All installed apps, by name, cached instead of fetched each time: read once,
/// and re-read only when the source reports a change. Loading a hundred icons
/// every time home is shown would make it slow.
class AppCatalog extends ChangeNotifier {
  AppCatalog(this._source);

  final AppSource _source;
  StreamSubscription<void>? _changes;

  List<InstalledApp> _apps = const [];
  Map<String, InstalledApp> _byId = const {};
  bool _loaded = false;

  /// All installed apps, sorted by name.
  List<InstalledApp> get apps => _apps;

  bool get loaded => _loaded;

  /// The app with [id], or null if it isn't installed or the apps haven't been
  /// read yet.
  InstalledApp? app(String id) => _byId[id];

  /// Reads the apps, and re-reads them whenever they change.
  Future<void> load() async {
    _changes ??= _source.changes.listen((_) => _read());
    await _read();
  }

  Future<void> _read() async {
    final apps = await _source.apps();
    apps.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    _apps = List.unmodifiable(apps);
    _byId = {for (final app in apps) app.id: app};
    _loaded = true;
    notifyListeners();
  }

  Future<void> launch(InstalledApp app) => _source.launch(app.id);

  @override
  void dispose() {
    _changes?.cancel();
    super.dispose();
  }
}

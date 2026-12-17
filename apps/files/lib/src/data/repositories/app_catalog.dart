import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/app.dart';
import '../services/app_source.dart';

/// Every app installed, by name, kept rather than asked for again: read
/// once, and read again only when the source says the apps changed.
/// Drawing a hundred icons each time home is shown would make it slow.
class AppCatalog extends ChangeNotifier {
  AppCatalog(this._source);

  final AppSource _source;
  StreamSubscription<void>? _changes;

  List<InstalledApp> _apps = const [];
  Map<String, InstalledApp> _byId = const {};
  bool _loaded = false;

  /// Every app, by name.
  List<InstalledApp> get apps => _apps;

  bool get loaded => _loaded;

  /// The app [id] names; none where it is not installed, or not yet read.
  InstalledApp? app(String id) => _byId[id];

  /// Reads the apps, and reads them again whenever they change.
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

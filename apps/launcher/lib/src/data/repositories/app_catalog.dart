import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/app.dart';
import '../services/app_source.dart';

/// Every app there is to open, by name, kept rather than asked for again:
/// read once, and read again only when the source says the apps changed.
/// Drawing a hundred icons each time home is shown would make it slow.
class AppCatalog extends ChangeNotifier {
  AppCatalog(this._source);

  final AppSource _source;
  StreamSubscription<void>? _changes;

  List<LaunchableApp> _apps = const [];
  bool _loaded = false;

  /// Every app, by name.
  List<LaunchableApp> get apps => _apps;

  bool get loaded => _loaded;

  /// Reads the apps, and reads them again whenever they change.
  Future<void> load() async {
    _changes ??= _source.changes.listen((_) => _read());
    await _read();
  }

  Future<void> _read() async {
    final apps = await _source.apps();
    apps.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    _apps = List.unmodifiable(apps);
    _loaded = true;
    notifyListeners();
  }

  Future<void> launch(LaunchableApp app) => _source.launch(app);

  @override
  void dispose() {
    _changes?.cancel();
    super.dispose();
  }
}

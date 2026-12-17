import 'package:flutter/foundation.dart';

import '../../domain/app.dart';
import '../../domain/entry.dart';
import '../folder/folder_state.dart';

/// What home shows: the desktop folder, and, a swipe across, the apps
/// installed that the search finds.
@immutable
class HomeState {
  const HomeState({required this.desktop, this.apps = const [], this.query = ''});

  /// The desktop folder: what is on it and where.
  final FolderState desktop;

  /// The apps the search finds, by name; every one where it is empty.
  final List<InstalledApp> apps;

  /// What the apps are narrowed to.
  final String query;

  /// Whether [app] is on the desktop already, as a file that starts it.
  bool isPinned(InstalledApp app) => desktop.entries.any((e) => e is AppEntry && e.android == app.id);
}

import 'package:flutter/widgets.dart';

import '../../domain/app.dart';
import '../../domain/entry.dart';
import '../folder/folder_state.dart';

/// What home shows: the desktop folder, and one swipe across, the installed
/// apps matching the search.
@immutable
class HomeState {
  const HomeState({
    required this.desktop,
    this.apps = const [],
    this.query = '',
    this.wallpaper,
    this.transparency = true,
  });

  /// The desktop folder: its contents and their positions.
  final FolderState desktop;

  /// The apps matching the search, sorted by name; all apps when the search is
  /// empty.
  final List<InstalledApp> apps;

  /// The current app search text.
  final String query;

  /// The wallpaper behind home. The page background color is used when null.
  final ImageProvider? wallpaper;

  /// Whether the user allows frosted surfaces (a Klaku-wide setting), shown in
  /// home's settings.
  final bool transparency;

  /// Whether [app] is already on the desktop, as a file that launches it.
  bool isPinned(InstalledApp app) => desktop.entries.any((e) => e is AppEntry && e.android == app.id);
}

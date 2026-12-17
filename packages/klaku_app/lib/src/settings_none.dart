import 'settings.dart';

/// On the web, settings live in memory, for the page's while.
SettingsSource platformSettings() => MemorySettings();

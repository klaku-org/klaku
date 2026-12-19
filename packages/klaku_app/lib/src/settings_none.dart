import 'settings.dart';

/// On the web, settings live in memory for the life of the page.
SettingsSource platformSettings() => MemorySettings();

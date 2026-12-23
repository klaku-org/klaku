/// An access Files must ask the system for before it can show any files, such
/// as Android's all-files access.
class StorageAccess {
  const StorageAccess({required this.granted, required this.hasAccess, required this.ask});

  /// Whether Files had it when it started.
  final bool granted;

  final Future<bool> Function() hasAccess;

  /// Asks the system for it. From Android 11, the answer arrives as the app
  /// resumes.
  final Future<void> Function() ask;
}

/// How Files shows folders: in one window with a sidebar and a history, or as
/// pages pushed and popped, one per folder, on a phone.
enum FilesLayout { window, pages }

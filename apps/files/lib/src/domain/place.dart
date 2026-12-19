import 'package:flutter/foundation.dart';

/// A folder above the open one, as shown in the trail over its name: somewhere
/// to go back to, plus the subfolders its chevron menu lists.
@immutable
class Crumb {
  const Crumb({required this.name, required this.path, this.folders = const []});

  final String name;

  /// Its path, which going back to it opens.
  final String path;

  /// The names of its subfolders: the next folder down the trail and its
  /// siblings.
  final List<String> folders;
}

/// The kind of a sidebar place: a standard home folder, a folder the user
/// added, or a device.
enum PlaceKind { desktop, documents, pictures, music, videos, downloads, trash, folder, device }

/// A place in the sidebar, one press away.
@immutable
class Place {
  const Place({required this.name, required this.path, required this.kind, this.count, this.removable = false});

  final String name;
  final String path;
  final PlaceKind kind;

  /// The number of items in it, where it's worth showing (the desktop).
  final int? count;

  /// Whether it's a device that can be ejected.
  final bool removable;

  /// The sidebar section it belongs to: a folder the user added, or a device.
  bool get isKept => kind == PlaceKind.folder;
  bool get isDevice => kind == PlaceKind.device;
}

import 'package:flutter/foundation.dart';

/// A folder above the one open, as the trail over its name shows it: one
/// to go back to, and the folders in it, which its chevron lists.
@immutable
class Crumb {
  const Crumb({required this.name, required this.path, this.folders = const []});

  final String name;

  /// Where it is, which going back to it opens.
  final String path;

  /// The names of the folders in it: the one below it in the trail and
  /// those beside that one.
  final List<String> folders;
}

/// What a place in the sidebar is: one of the folders every home has, a
/// folder kept there, or a device.
enum PlaceKind { desktop, documents, pictures, music, videos, downloads, trash, folder, device }

/// A place to go in one press, down the side of the window.
@immutable
class Place {
  const Place({required this.name, required this.path, required this.kind, this.count, this.removable = false});

  final String name;
  final String path;
  final PlaceKind kind;

  /// How many things are in it, where that is worth showing: the desktop's.
  final int? count;

  /// A device that can be ejected.
  final bool removable;

  /// Whether it is one of a home's own folders, kept or a device: the
  /// sidebar's sections.
  bool get isKept => kind == PlaceKind.folder;
  bool get isDevice => kind == PlaceKind.device;
}

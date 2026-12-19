import 'package:flutter/widgets.dart';

/// An app installed on the phone, which home lists and can pin: what it is
/// called, what starts it and what it looks like. Not a file until it is
/// pinned; then an [AppEntry] of a `.desktop` file names it.
@immutable
class InstalledApp {
  const InstalledApp({required this.id, required this.label, this.image, this.tinted = false, this.colourImage});

  /// What starts it: on Android, its activity's component name.
  final String id;

  final String label;

  /// Its icon as it ships, where there is a picture of it.
  final ImageProvider? image;

  /// Whether [image] is one colour, as Android's themed icons are, to be
  /// drawn in the tile's ink.
  final bool tinted;

  /// The icon in colour, where [image] is its one-colour layer: what its
  /// tile takes its colour from.
  final ImageProvider? colourImage;

  @override
  bool operator ==(Object other) =>
      other is InstalledApp &&
      other.id == id &&
      other.label == label &&
      other.image == image &&
      other.tinted == tinted &&
      other.colourImage == colourImage;

  @override
  int get hashCode => Object.hash(id, label, image, tinted, colourImage);

  @override
  String toString() => 'InstalledApp($label, $id)';
}

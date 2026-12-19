import 'package:flutter/widgets.dart';

/// An app installed on the phone, which home lists and can pin: its name, how
/// to launch it and its icon. It isn't a file until it's pinned; then an
/// [AppEntry] for a `.desktop` file refers to it.
@immutable
class InstalledApp {
  const InstalledApp({required this.id, required this.label, this.image, this.tinted = false, this.colourImage});

  /// What launches it: on Android, its activity's component name.
  final String id;

  final String label;

  /// The app's own icon, if available as an image.
  final ImageProvider? image;

  /// Whether [image] is single-color, like Android's themed icons, and should
  /// be drawn in the tile's foreground color.
  final bool tinted;

  /// The full-color icon when [image] is its single-color layer; the tile takes
  /// its color from it.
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

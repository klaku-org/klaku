import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// An app the launcher can open: what it is called and what it looks like.
@immutable
class LaunchableApp {
  const LaunchableApp({required this.id, required this.label, required this.icon});

  /// What opens it: on Android, its activity's component name.
  final String id;

  final String label;
  final AppIcon icon;

  @override
  bool operator ==(Object other) => other is LaunchableApp && other.id == id && other.label == label && other.icon == icon;

  @override
  int get hashCode => Object.hash(id, label, icon);

  @override
  String toString() => 'LaunchableApp($label, $id)';
}

/// How an app is drawn on its tile.
@immutable
sealed class AppIcon {
  const AppIcon();
}

/// A glyph from the design system's icons: a Klaku app's, or a sample's.
final class GlyphIcon extends AppIcon {
  const GlyphIcon(this.glyph);

  final IconData glyph;

  @override
  bool operator ==(Object other) => other is GlyphIcon && other.glyph == glyph;

  @override
  int get hashCode => glyph.hashCode;
}

/// A picture, as another app ships it: [themed] where it is one colour, as
/// Android's themed icons are, to be written in the tile's ink.
final class PictureIcon extends AppIcon {
  const PictureIcon(this.png, {required this.themed});

  final Uint8List png;
  final bool themed;

  @override
  bool operator ==(Object other) => other is PictureIcon && identical(other.png, png) && other.themed == themed;

  @override
  int get hashCode => Object.hash(identityHashCode(png), themed);
}

import 'package:flutter/widgets.dart';

import '../foundation/colors.dart';
import '../foundation/metrics.dart';
import 'theme.dart';

/// Sets [child] on another background: a sunken well, a raised panel, the
/// opposite brightness, or a swatch's paper. Inside, every color role is
/// recomputed for that background, so nothing inside needs to know what it's
/// on: an icon button on a yellow note is just an icon button, with the note's
/// ink, hover overlay and a focus ring that reads on it.
///
/// Fills [child] with the tone's background unless [fill] is false, and sets
/// the default text and icon color to its ink.
///
/// {@category Theme}
class KTone extends StatelessWidget {
  /// Recessed into the page: a well, a keypad.
  const KTone.sunken({required this.child, this.fill = true, super.key}) : _tone = _Tone.sunken, swatch = null;

  /// Raised above the page: a panel, a menu.
  const KTone.raised({required this.child, this.fill = true, super.key}) : _tone = _Tone.raised, swatch = null;

  /// In the opposite brightness: a tooltip, a toast.
  const KTone.inverse({required this.child, this.fill = true, super.key}) : _tone = _Tone.inverse, swatch = null;

  /// On a swatch's paper: a colored note, a tile.
  const KTone.swatch(KSwatchName this.swatch, {required this.child, this.fill = true, super.key})
    : _tone = _Tone.swatch;

  final Widget child;
  final bool fill;
  final KSwatchName? swatch;
  final _Tone _tone;

  /// This tone's colors in [scheme].
  KColors colorsIn(KScheme scheme) => scheme.colorsFor(switch (_tone) {
    _Tone.sunken => scheme.sunken,
    _Tone.raised => scheme.raised,
    _Tone.inverse => scheme.inverse,
    _Tone.swatch => scheme.swatchTone(swatch!),
  });

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = colorsIn(theme.scheme);
    Widget result = DefaultTextStyle.merge(
      style: TextStyle(color: colors.ink),
      child: IconTheme.merge(
        data: IconThemeData(color: colors.ink),
        child: child,
      ),
    );
    if (fill) result = ColoredBox(color: colors.background, child: result);
    // Eased as the page is, when the scheme changes under it.
    return AnimatedKlakuTheme(
      data: theme.copyWith(colors: colors),
      duration: KMotion.of(context).slow,
      child: result,
    );
  }
}

enum _Tone { sunken, raised, inverse, swatch }

import 'package:flutter/widgets.dart';

/// A name on one line, cut in the middle when it does not fit, so both its
/// start and its end stay: `Letter to the c…ncil.odt`. For file names,
/// whose extension tells one from another, and anything else whose end
/// matters as much as its start.
///
/// Flutter's ellipsis only cuts at the end. A screen reader hears the whole
/// name.
class KMiddleText extends StatelessWidget {
  const KMiddleText(this.text, {this.style, super.key});

  final String text;

  /// Merged into the [DefaultTextStyle], as [Text]'s is.
  final TextStyle? style;

  static const _ellipsis = '…';

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(this.style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final shown = fit(text, constraints.maxWidth, style: style, textScaler: scaler, textDirection: direction);
        return Semantics(
          label: text,
          excludeSemantics: true,
          child: Text(shown, maxLines: 1, softWrap: false, overflow: TextOverflow.clip, style: style),
        );
      },
    );
  }

  /// [text] as it is shown in [width]: whole if it fits, otherwise as much
  /// of its start and end as fit around an ellipsis, the end keeping at
  /// least what follows its last dot.
  static String fit(
    String text,
    double width, {
    required TextStyle style,
    TextScaler textScaler = TextScaler.noScaling,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final painter = TextPainter(textDirection: textDirection, textScaler: textScaler, maxLines: 1);
    bool fits(String s) {
      painter.text = TextSpan(text: s, style: style);
      painter.layout();
      return painter.width <= width;
    }

    try {
      if (!width.isFinite || fits(text)) return text;
      final chars = text.characters.toList();
      // The end keeps the extension and a few letters before it.
      final dot = text.lastIndexOf('.');
      final ending = dot > 0 ? text.substring(dot).characters.length + 3 : 4;
      String cut(int kept) {
        final tail = kept < ending * 2 ? kept ~/ 2 : ending;
        final head = kept - tail;
        return '${chars.take(head).join()}$_ellipsis${chars.skip(chars.length - tail).join()}';
      }

      // The most letters kept that still fit.
      var low = 0, high = chars.length - 1;
      while (low < high) {
        final middle = (low + high + 1) ~/ 2;
        if (fits(cut(middle))) {
          low = middle;
        } else {
          high = middle - 1;
        }
      }
      return cut(low);
    } finally {
      painter.dispose();
    }
  }
}

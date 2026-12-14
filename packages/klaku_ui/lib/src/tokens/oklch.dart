import 'dart:math' as math;

/// A colour in sRGB, as eight bits a channel and an alpha: what every
/// token comes to. Plain Dart, so the tokens can be worked out and written
/// out (`tool/tokens.dart`) without Flutter.
class Rgb {
  const Rgb(this.argb);

  /// From channels 0 to 1, clamped; alpha 1 unless given.
  factory Rgb.fromUnit(double r, double g, double b, [double a = 1]) {
    int byte(double v) => (v.clamp(0, 1) * 255).round();
    return Rgb(byte(a) << 24 | byte(r) << 16 | byte(g) << 8 | byte(b));
  }

  /// `#RRGGBB` or `#AARRGGBB`.
  factory Rgb.hex(String hex) {
    final digits = hex.replaceFirst('#', '');
    final value = int.parse(digits, radix: 16);
    return Rgb(digits.length == 6 ? 0xFF000000 | value : value);
  }

  final int argb;

  double get a => (argb >> 24 & 0xFF) / 255;
  double get r => (argb >> 16 & 0xFF) / 255;
  double get g => (argb >> 8 & 0xFF) / 255;
  double get b => (argb & 0xFF) / 255;

  /// The same colour at [alpha].
  Rgb withAlpha(double alpha) => Rgb((alpha.clamp(0, 1) * 255).round() << 24 | argb & 0xFFFFFF);

  /// This colour laid over [under], as paint does: opaque if [under] is.
  Rgb over(Rgb under) {
    final alpha = a + under.a * (1 - a);
    if (alpha == 0) return const Rgb(0);
    double mix(double top, double bottom) => (top * a + bottom * under.a * (1 - a)) / alpha;
    return Rgb.fromUnit(mix(r, under.r), mix(g, under.g), mix(b, under.b), alpha);
  }

  /// WCAG 2's relative luminance.
  double get luminance {
    double linear(double v) => v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b);
  }

  /// WCAG 2's contrast ratio of this over [under], laid on it first.
  double contrastOn(Rgb under) {
    final top = over(under).luminance;
    final bottom = under.luminance;
    return (math.max(top, bottom) + 0.05) / (math.min(top, bottom) + 0.05);
  }

  /// `#RRGGBB`, or `#RRGGBBAA` where not opaque, as CSS writes it.
  String get css {
    String two(int v) => v.toRadixString(16).padLeft(2, '0');
    final rgb = two(argb >> 16 & 0xFF) + two(argb >> 8 & 0xFF) + two(argb & 0xFF);
    return a == 1 ? '#$rgb' : '#$rgb${two(argb >> 24 & 0xFF)}';
  }

  Oklch get oklch => Oklch.fromRgb(this);

  @override
  bool operator ==(Object other) => other is Rgb && other.argb == argb;

  @override
  int get hashCode => argb.hashCode;

  @override
  String toString() => css;
}

/// A colour in OKLCH: [l]ightness 0 to 1, [c]hroma from 0, [h]ue in
/// degrees. Even to the eye where sRGB is not: two colours a step of
/// lightness apart look a step apart whatever their hue, which is what lets
/// one table of lightness make a ramp of any colour.
class Oklch {
  const Oklch(this.l, this.c, this.h);

  factory Oklch.fromRgb(Rgb rgb) {
    double linear(double v) => v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    final r = linear(rgb.r), g = linear(rgb.g), b = linear(rgb.b);
    final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    final labL = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s;
    final labA = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
    final labB = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
    final hue = math.atan2(labB, labA) * 180 / math.pi;
    return Oklch(labL, math.sqrt(labA * labA + labB * labB), hue < 0 ? hue + 360 : hue);
  }

  final double l;
  final double c;
  final double h;

  Oklch copyWith({double? l, double? c, double? h}) => Oklch(l ?? this.l, c ?? this.c, h ?? this.h);

  /// In linear sRGB, unclamped: outside 0 to 1 where the colour is out of
  /// sRGB's gamut.
  (double, double, double) get _linear {
    final rad = h * math.pi / 180;
    final labA = c * math.cos(rad), labB = c * math.sin(rad);
    final l_ = l + 0.3963377774 * labA + 0.2158037573 * labB;
    final m_ = l - 0.1055613458 * labA - 0.0638541728 * labB;
    final s_ = l - 0.0894841775 * labA - 1.2914855480 * labB;
    final l3 = l_ * l_ * l_, m3 = m_ * m_ * m_, s3 = s_ * s_ * s_;
    return (
      4.0767416621 * l3 - 3.3077115913 * m3 + 0.2309699292 * s3,
      -1.2684380046 * l3 + 2.6097574011 * m3 - 0.3413193965 * s3,
      -0.0041960863 * l3 - 0.7034186147 * m3 + 1.7076147010 * s3,
    );
  }

  bool get inGamut {
    const e = 1e-6;
    final (r, g, b) = _linear;
    return r >= -e && r <= 1 + e && g >= -e && g <= 1 + e && b >= -e && b <= 1 + e;
  }

  /// The nearest colour sRGB can show: the same lightness and hue, its
  /// chroma lowered until it fits, as CSS Color 4 maps a colour into gamut.
  Oklch clamped() {
    if (inGamut) return this;
    var low = 0.0, high = c;
    for (var i = 0; i < 24; i++) {
      final mid = (low + high) / 2;
      if (copyWith(c: mid).inGamut) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return copyWith(c: low);
  }

  Rgb get rgb {
    double gamma(double v) => v <= 0.0031308 ? 12.92 * v : 1.055 * math.pow(v, 1 / 2.4) - 0.055;
    final (r, g, b) = clamped()._linear;
    return Rgb.fromUnit(gamma(r.clamp(0, 1)), gamma(g.clamp(0, 1)), gamma(b.clamp(0, 1)));
  }

  @override
  String toString() => 'oklch(${l.toStringAsFixed(4)} ${c.toStringAsFixed(4)} ${h.toStringAsFixed(1)})';
}

double _cbrt(double v) => v < 0 ? -math.pow(-v, 1 / 3).toDouble() : math.pow(v, 1 / 3).toDouble();

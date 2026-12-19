import 'dart:convert';

import 'oklch.dart';
import 'scheme.dart';
import 'type.dart';

/// The schemes to export, by the names used in files and CSS.
final _schemes = {
  'light': (KBrightness.light, KContrast.normal),
  'dark': (KBrightness.dark, KContrast.normal),
  'light-high': (KBrightness.light, KContrast.high),
  'dark-high': (KBrightness.dark, KContrast.high),
};

/// Every color in a scheme, by token path: the page's roles, plus each swatch's
/// paper, inks, rule and mark.
Map<String, Rgb> _colours(KBrightness b, KContrast c) {
  final page = resolveRoles(brightness: b, contrast: c, tone: KToneSpec.page(b));
  return {
    for (final role in KRole.values) 'role.${role.name}': page[role]!,
    for (final name in KSwatchName.values)
      ...() {
        final paper = resolveRoles(brightness: b, contrast: c, tone: KToneSpec.swatch(name, b));
        return {
          'swatch.${name.name}.paper': paper[KRole.background]!,
          'swatch.${name.name}.ink': paper[KRole.ink]!,
          'swatch.${name.name}.inkMuted': paper[KRole.inkMuted]!,
          'swatch.${name.name}.rule': paper[KRole.rule]!,
          'swatch.${name.name}.mark': resolveMark(name, b, c, page[KRole.background]!),
        };
      }(),
  };
}

/// Each scheme as a Design Tokens (DTCG 2025.10) file, by file name, for design
/// tools and anything other than Flutter.
Map<String, String> designTokenFiles() => {
  for (final MapEntry(key: name, value: (b, c)) in _schemes.entries) 'klaku.$name.tokens.json': _dtcg(_colours(b, c)),
};

String _dtcg(Map<String, Rgb> colours) {
  final root = <String, Object?>{
    r'$description':
        'Klaku\'s colours and type, from klaku_ui (lib/src/tokens). Written by tool/tokens.dart; do not edit.',
    'typography': {
      for (final MapEntry(key: name, value: s) in kTypeScale.entries)
        name: {
          r'$type': 'typography',
          r'$value': {
            'fontFamily': s.mono ? KFaces.mono : KFaces.sans,
            'fontSize': {'value': s.size, 'unit': 'px'},
            'fontWeight': s.weight,
            'letterSpacing': {'value': s.tracking, 'unit': 'px'},
            'lineHeight': s.line / s.size,
          },
        },
    },
  };
  for (final MapEntry(key: path, value: rgb) in colours.entries) {
    var group = root.putIfAbsent('color', () => <String, Object?>{}) as Map<String, Object?>;
    final parts = path.split('.');
    for (final part in parts.take(parts.length - 1)) {
      group = group.putIfAbsent(part, () => <String, Object?>{}) as Map<String, Object?>;
    }
    double round(double v) => (v * 10000).round() / 10000;
    group[parts.last] = {
      r'$type': 'color',
      r'$value': {
        'colorSpace': 'srgb',
        'components': [round(rgb.r), round(rgb.g), round(rgb.b)],
        'alpha': round(rgb.a),
        'hex': rgb.withAlpha(1).css,
      },
    };
  }
  return '${const JsonEncoder.withIndent('  ').convert(root)}\n';
}

String _px(double v) => '${v == v.roundToDouble() ? v.round() : v}px';

/// The tokens as CSS custom properties: font faces and the type scale
/// (`--k-type-body`, a `font` shorthand), and the colors (`--k-ink`), for light
/// mode, dark mode where the system prefers it, and each with higher contrast
/// where requested.
String cssTokens() {
  String kebab(String path) => path
      .replaceAllMapped(RegExp('[A-Z]'), (m) => '-${m[0]!.toLowerCase()}')
      .replaceAll('.', '-')
      .replaceFirst('role-', '');
  String block(String selector, String indent, KBrightness b, KContrast c) {
    final lines = [
      for (final MapEntry(key: path, value: rgb) in _colours(b, c).entries) '$indent  --k-${kebab(path)}: ${rgb.css};',
    ];
    return '$indent$selector {\n${lines.join('\n')}\n$indent}';
  }

  return [
    '/* Klaku\'s type and colours, from klaku_ui (lib/src/tokens), written',
    '   by its tool/tokens.dart: do not edit. Every app draws by the same. */',
    '',
    ':root {',
    '  --k-font-sans: "${KFaces.sans}", system-ui, sans-serif;',
    '  --k-font-mono: "${KFaces.mono}", ui-monospace, monospace;',
    for (final MapEntry(key: name, value: s) in kTypeScale.entries)
      '  --k-type-${kebab(name)}: ${s.weight} ${_px(s.size)}/${_px(s.line)} var(--k-font-${s.mono ? 'mono' : 'sans'});',
    '}',
    '',
    block(':root', '', KBrightness.light, KContrast.normal),
    '',
    '@media (prefers-contrast: more) {\n${block(':root', '  ', KBrightness.light, KContrast.high)}\n}',
    '',
    '@media (prefers-color-scheme: dark) {\n${block(':root', '  ', KBrightness.dark, KContrast.normal)}\n}',
    '',
    '@media (prefers-color-scheme: dark) and (prefers-contrast: more) {\n${block(':root', '  ', KBrightness.dark, KContrast.high)}\n}',
    '',
  ].join('\n');
}

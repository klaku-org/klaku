import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:widgetbook/widgetbook.dart';

/// The environment every use case is drawn in, chosen once for all of them:
/// light or dark, contrast, density, accent, language and text direction. Each
/// use case is wrapped in a [KApp] with these settings, as an app would be.
@immutable
class KlakuSetting {
  const KlakuSetting({
    required this.mode,
    required this.contrast,
    required this.density,
    required this.accent,
    required this.locale,
    required this.direction,
  });

  final KThemeMode mode;
  final KContrast contrast;
  final KDensity density;
  final KlakuAccent accent;
  final Locale locale;
  final TextDirection direction;
}

/// An accent a user might choose, to check that every color holds up with it.
@immutable
class KlakuAccent {
  const KlakuAccent(this.name, this.color);

  final String name;

  /// The accent color. Klaku blue when null.
  final Color? color;

  // A sample of the system accents a person picks; not the design system's.
  static const all = [
    KlakuAccent('klaku blue', null),
    KlakuAccent('green', Color(0xFF2E7D32)),
    KlakuAccent('purple', Color(0xFF7B1FA2)),
    KlakuAccent('orange', Color(0xFFE65100)),
  ];
}

class KlakuAddon extends WidgetbookAddon<KlakuSetting> {
  KlakuAddon() : super(name: 'Klaku');

  static const _modes = [KThemeMode.light, KThemeMode.dark];
  static const _densities = [KDensity.compact, KDensity.comfortable];
  static const _directions = [TextDirection.ltr, TextDirection.rtl];

  @override
  List<Field> get fields => [
    ObjectSegmentedField<KThemeMode>(
      name: 'theme',
      values: _modes,
      initialValue: KThemeMode.light,
      labelBuilder: (m) => m.name,
    ),
    ObjectSegmentedField<KContrast>(
      name: 'contrast',
      values: KContrast.values,
      initialValue: KContrast.normal,
      labelBuilder: (c) => c.name,
    ),
    ObjectSegmentedField<KDensity>(
      name: 'density',
      values: _densities,
      initialValue: KDensity.compact,
      labelBuilder: (d) => d == KDensity.compact ? 'mouse' : 'touch',
    ),
    ObjectDropdownField<KlakuAccent>(
      name: 'accent',
      values: KlakuAccent.all,
      initialValue: KlakuAccent.all.first,
      labelBuilder: (a) => a.name,
    ),
    ObjectSegmentedField<Locale>(
      name: 'language',
      values: KLocalizations.supportedLocales,
      initialValue: KLocalizations.supportedLocales.first,
      labelBuilder: (l) => l.languageCode,
    ),
    ObjectSegmentedField<TextDirection>(
      name: 'direction',
      values: _directions,
      initialValue: TextDirection.ltr,
      labelBuilder: (d) => d.name,
    ),
  ];

  @override
  KlakuSetting valueFromQueryGroup(Map<String, String> group) => KlakuSetting(
    mode: valueOf<KThemeMode>('theme', group)!,
    contrast: valueOf<KContrast>('contrast', group)!,
    density: valueOf<KDensity>('density', group)!,
    accent: valueOf<KlakuAccent>('accent', group)!,
    locale: valueOf<Locale>('language', group)!,
    direction: valueOf<TextDirection>('direction', group)!,
  );

  @override
  Widget buildUseCase(BuildContext context, Widget child, KlakuSetting setting) => KApp(
    themeMode: setting.mode,
    contrast: setting.contrast,
    density: setting.density,
    accent: setting.accent.color,
    locale: setting.locale,
    home: Directionality(
      textDirection: setting.direction,
      child: KPage(child: child),
    ),
  );
}

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../components/toast.dart';
import '../foundation/colors.dart';
import '../foundation/grid.dart';
import '../foundation/metrics.dart';
import '../foundation/typography.dart';
import '../theme/clear_window.dart';
import '../theme/theme.dart';
import '../theme/transparency.dart';
import 'localizations.dart';
import 'page_route.dart';
import 'scroll_behavior.dart';

/// Whether an app is light, dark, or follows the system.
///
/// {@category App}
enum KThemeMode { system, light, dark }

/// An app's root widget, replacing `MaterialApp`: a [WidgetsApp] with the Klaku
/// theme applied to everything, including the overlay. The design system's part
/// of an app, with no I/O of its own: Klaku apps use `KlakuApp`
/// (package:klaku_app), which wraps this, opens the app to agents, and reads
/// the system accent and contrast.
///
/// The theme follows the system brightness unless [themeMode] overrides it,
/// animating between light and dark. Contrast is [contrast], or high when the
/// system requests it; the accent is [accent], or Klaku blue. Density follows
/// the platform unless [density] is given. Text, icons, the text cursor and
/// selection, and scrollbars take their defaults from the theme, and the window
/// is filled with the background color.
///
/// {@category App}
class KApp extends StatelessWidget {
  const KApp({
    this.home,
    this.title = '',
    this.themeMode = KThemeMode.system,
    this.density,
    this.accent,
    this.contrast,
    this.transparency = true,
    this.seeThrough = false,
    this.builder,
    this.navigatorKey,
    this.onGenerateRoute,
    this.locale,
    this.localizationsDelegates,
    this.supportedLocales = KLocalizations.supportedLocales,
    this.debugShowCheckedModeBanner = false,
    super.key,
  });

  final Widget? home;

  /// The app's name, shown in the task switcher.
  final String title;

  final KThemeMode themeMode;

  /// The density. If null, uses the platform default: compact on the desktop,
  /// comfortable on a phone.
  final KDensity? density;

  /// The accent color. Klaku blue when null.
  final Color? accent;

  /// The contrast level. When null, high if the system requests more contrast.
  final KContrast? contrast;

  /// Whether surfaces may be translucent and frosted, by user preference.
  /// Always off in high contrast. See [KTransparency].
  final bool transparency;

  /// Whether the window is transparent wherever nothing is drawn, so the
  /// desktop shows through: the runner opened it that way, on a compositor that
  /// supports it (`AppWindow.seeThrough`). The window isn't then filled with
  /// the background, and a [KFrosted] lets what's behind show through, tinted,
  /// for the compositor to blur if it can.
  final bool seeThrough;

  /// Wraps the app's content inside the theme, for things every page needs,
  /// such as a text scale.
  final TransitionBuilder? builder;

  final GlobalKey<NavigatorState>? navigatorKey;
  final RouteFactory? onGenerateRoute;
  final Locale? locale;
  final Iterable<LocalizationsDelegate<dynamic>>? localizationsDelegates;
  final Iterable<Locale> supportedLocales;
  final bool debugShowCheckedModeBanner;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      home: home,
      title: title,
      color: accent ?? KColors.light.accent,
      navigatorKey: navigatorKey,
      onGenerateRoute: onGenerateRoute,
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
          KPageRoute<T>(settings: settings, builder: builder),
      locale: locale,
      // The design system's words, and Flutter's, in every language there
      // are words for; then the app's own.
      localizationsDelegates: [
        KLocalizations.delegate,
        const KWidgetsLocalizationsDelegate(),
        ...?localizationsDelegates,
      ],
      supportedLocales: supportedLocales,
      debugShowCheckedModeBanner: debugShowCheckedModeBanner,
      // Inside the app's MediaQuery, which says what the system's brightness
      // is, and over the navigator, so its routes and overlay are themed.
      builder: (context, child) {
        final dark = switch (themeMode) {
          KThemeMode.light => false,
          KThemeMode.dark => true,
          KThemeMode.system => MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        };
        final density = this.density ?? KDensity.forPlatform(defaultTargetPlatform);
        final scheme = KScheme(
          brightness: dark ? Brightness.dark : Brightness.light,
          contrast: contrast ?? (MediaQuery.highContrastOf(context) ? KContrast.high : KContrast.normal),
          accent: accent,
        );
        return AnimatedKlakuTheme(
          data: KlakuThemeData.from(scheme, density: density),
          duration: KMotion.of(context).slow,
          child: KTransparency(
            enabled: transparency,
            child: KlakuDefaults(
              fill: !seeThrough,
              child: KToasts(child: _clear(builder?.call(context, child) ?? child ?? const SizedBox.shrink())),
            ),
          ),
        );
      },
    );
  }

  Widget _clear(Widget child) => seeThrough ? ClearWindow(child: child) : child;
}

/// The defaults [KApp] sets below its theme, for a subtree that has a theme but
/// no app, e.g. in a test or a window drawn by another app's root. Below it,
/// text scales as [KTextScaler] specifies, and the layout grid matches the
/// subtree's own width ([KLayoutScope]) rather than the screen's.
///
/// {@category App}
class KlakuDefaults extends StatelessWidget {
  const KlakuDefaults({required this.child, this.fill = true, super.key});

  final Widget child;

  /// Whether to fill behind [child] with the background color.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    Widget result = DefaultTextStyle(
      style: theme.typography.body.copyWith(color: colors.ink),
      child: IconTheme(
        data: IconThemeData(color: colors.ink, size: theme.density.iconSize),
        child: DefaultSelectionStyle(
          cursorColor: colors.accentInk,
          selectionColor: colors.selection,
          child: ScrollConfiguration(
            behavior: const KScrollBehavior(),
            child: KLayoutScope(child: child),
          ),
        ),
      ),
    );
    if (fill) result = ColoredBox(color: colors.background, child: result);
    final media = MediaQuery.maybeOf(context);
    if (media != null && media.textScaler is! KTextScaler) {
      result = MediaQuery(
        data: media.copyWith(textScaler: KTextScaler(media.textScaler)),
        child: result,
      );
    }
    return result;
  }
}

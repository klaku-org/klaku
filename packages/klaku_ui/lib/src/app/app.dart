import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_agent/klaku_agent.dart';

import '../foundation/colors.dart';
import '../foundation/grid.dart';
import '../foundation/metrics.dart';
import '../foundation/typography.dart';
import '../theme/theme.dart';
import 'page_route.dart';
import 'scroll_behavior.dart';

/// Whether an app is light, dark, or as the system is.
enum KThemeMode { system, light, dark }

/// An app's root, in place of `MaterialApp`: a [WidgetsApp] with the Klaku
/// theme over everything in it, the overlay included.
///
/// The theme follows the system's brightness unless [themeMode] says
/// otherwise, easing between the two, and its contrast when it asks for
/// more. Density is the platform's unless [density] is given. Text, icons, the text cursor and selection, and
/// scrollbars take their defaults from the theme, and the window is filled
/// with the background. It is open to agents under [id].
class KlakuApp extends StatelessWidget {
  const KlakuApp({
    required this.id,
    this.home,
    this.title = '',
    this.themeMode = KThemeMode.system,
    this.density,
    this.builder,
    this.navigatorKey,
    this.onGenerateRoute,
    this.locale,
    this.localizationsDelegates,
    this.supportedLocales = const [Locale('en', 'US')],
    this.debugShowCheckedModeBanner = false,
    super.key,
  });

  /// The app's name among Klaku's, `calculator`: what an agent finds it by.
  /// Every app built on this is open to agents, when the user opens it
  /// ([KlakuAgent.listen]).
  final String id;

  final Widget? home;

  /// The app's name, for the task switcher.
  final String title;

  final KThemeMode themeMode;

  /// Null for the platform's: compact on the desktop, comfortable on a phone.
  final KDensity? density;

  /// Wraps what the app shows, under the theme: for what every page needs,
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
    // Once a process, whatever is built again.
    KlakuAgent.listen(id);
    return WidgetsApp(
      home: home,
      title: title,
      color: KColors.light.accent,
      navigatorKey: navigatorKey,
      onGenerateRoute: onGenerateRoute,
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) => KPageRoute<T>(settings: settings, builder: builder),
      locale: locale,
      localizationsDelegates: localizationsDelegates,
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
          contrast: MediaQuery.highContrastOf(context) ? KContrast.high : KContrast.normal,
        );
        return AnimatedKlakuTheme(
          data: KlakuThemeData.from(scheme, density: density),
          duration: KMotion.of(context).slow,
          child: KlakuDefaults(child: builder?.call(context, child) ?? child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}

/// The defaults a [KlakuApp] sets under its theme, for a subtree that has a
/// theme but no app: a test, a window drawn by another app's root. Under them
/// text scales as [KTextScaler] says, and the layout grid is the one for
/// the room the subtree is given ([KLayoutScope]), not the screen's.
class KlakuDefaults extends StatelessWidget {
  const KlakuDefaults({required this.child, this.fill = true, super.key});

  final Widget child;

  /// Whether to fill behind [child] with the background.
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
          child: ScrollConfiguration(behavior: const KScrollBehavior(), child: KLayoutScope(child: child)),
        ),
      ),
    );
    if (fill) result = ColoredBox(color: colors.background, child: result);
    final media = MediaQuery.maybeOf(context);
    if (media != null && media.textScaler is! KTextScaler) {
      result = MediaQuery(data: media.copyWith(textScaler: KTextScaler(media.textScaler)), child: result);
    }
    return result;
  }
}

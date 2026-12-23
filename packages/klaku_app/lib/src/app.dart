import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'appearance.dart';
import 'platform.dart';
import 'settings.dart';

/// A Klaku app's root widget: the design system's [KApp], opened to agents
/// under [id], using the accent and contrast the user set for their system, and
/// applying Klaku's own settings ([KlakuSettings]), updating as any of them
/// change.
///
/// Everything else is handled by [KApp]: the theme follows the system
/// brightness unless [themeMode] overrides it, and the density follows the
/// platform.
class KlakuApp extends StatefulWidget {
  const KlakuApp({
    required this.id,
    this.home,
    this.title = '',
    this.themeMode = KThemeMode.system,
    this.density,
    this.accent,
    this.seeThrough = false,
    this.builder,
    this.navigatorKey,
    this.onGenerateRoute,
    this.locale,
    this.localizationsDelegates,
    this.supportedLocales = KLocalizations.supportedLocales,
    this.platform,
    this.appearance,
    this.settings,
    super.key,
  });

  /// The app's Klaku name, e.g. `calculator`, which agents use to find it.
  /// Every app built on this widget can be opened to agents when the user
  /// enables it ([KlakuAgent.listen]).
  final String id;

  final Widget? home;

  /// The app's name, shown in the task switcher.
  final String title;

  final KThemeMode themeMode;

  /// The density. If null, uses the platform default: compact on the desktop,
  /// comfortable on a phone.
  final KDensity? density;

  /// An app-specific accent the user chose in the app, overriding the system
  /// accent. If null, the system accent is used, or Klaku blue if there is
  /// none.
  final Color? accent;

  /// Whether the window should be transparent where nothing is drawn, so
  /// frosted surfaces such as a [KSidebar] show the desktop behind. Only takes
  /// effect where the compositor blurs behind windows
  /// ([AppWindow.makeSeeThrough]); the window stays opaque elsewhere. See
  /// [KApp.seeThrough].
  final bool seeThrough;

  /// Wraps the app's content inside the theme, for things every page needs,
  /// such as a text scale.
  final TransitionBuilder? builder;

  final GlobalKey<NavigatorState>? navigatorKey;
  final RouteFactory? onGenerateRoute;
  final Locale? locale;
  final Iterable<LocalizationsDelegate<dynamic>>? localizationsDelegates;
  final Iterable<Locale> supportedLocales;

  /// The platform the app was given, whose appearance and settings it
  /// follows. Without one, it follows [appearance] and [settings], or the
  /// platform's own.
  final KlakuPlatform? platform;

  /// Where the system appearance comes from. Defaults to the platform; tests
  /// can provide their own.
  final AppearanceSource? appearance;

  /// Where Klaku's own settings ([KlakuSettings]) come from. Defaults to the
  /// platform; tests can provide their own.
  final SettingsSource? settings;

  @override
  State<KlakuApp> createState() => _KlakuAppState();
}

class _KlakuAppState extends State<KlakuApp> {
  StreamSubscription<SystemAppearance>? _watching;
  StreamSubscription<KlakuSettings>? _following;
  var _system = SystemAppearance.none;
  var _settings = KlakuSettings.defaults;

  /// Whether the window was made transparent. Evaluated once, when it's made
  /// so.
  late final _seeThrough = widget.seeThrough && (widget.platform?.window ?? AppWindow.current).makeSeeThrough();

  @override
  void initState() {
    super.initState();
    // Once a process, whatever is built again.
    KlakuAgent.listen(widget.id);
    _watch();
    _follow();
  }

  @override
  void didUpdateWidget(KlakuApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.platform != widget.platform || oldWidget.appearance != widget.appearance) {
      _watching?.cancel();
      _watch();
    }
    if (oldWidget.platform != widget.platform || oldWidget.settings != widget.settings) {
      _following?.cancel();
      _follow();
    }
  }

  void _watch() {
    _watching = (widget.platform?.appearance ?? widget.appearance ?? AppearanceSource.platform()).watch().listen((
      system,
    ) {
      if (mounted && system != _system) setState(() => _system = system);
    });
  }

  void _follow() {
    _following = (widget.platform?.settings ?? widget.settings ?? SettingsSource.platform()).watch().listen((settings) {
      if (mounted && settings != _settings) setState(() => _settings = settings);
    });
  }

  @override
  void dispose() {
    _watching?.cancel();
    _following?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KApp(
    home: widget.home,
    title: widget.title,
    themeMode: widget.themeMode,
    density: widget.density,
    accent: widget.accent ?? _system.accent,
    // High where the portal asks; otherwise KApp asks Flutter.
    contrast: _system.highContrast ? KContrast.high : null,
    transparency: _settings.transparency,
    seeThrough: _seeThrough,
    builder: widget.builder,
    navigatorKey: widget.navigatorKey,
    onGenerateRoute: widget.onGenerateRoute,
    locale: widget.locale,
    localizationsDelegates: widget.localizationsDelegates,
    supportedLocales: widget.supportedLocales,
  );
}

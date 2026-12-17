import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'appearance.dart';
import 'settings.dart';

/// A Klaku app's root: the design system's [KApp], open to agents under
/// [id], in the accent the person chose for their system and with the
/// contrast it asks for, and as Klaku's own settings say ([KlakuSettings]),
/// followed as they change.
///
/// Everything else is [KApp]'s: the theme follows the system's brightness
/// unless [themeMode] says otherwise, and density the platform.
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
    this.appearance,
    this.settings,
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

  /// An accent of the app's own, over the system's: one the person chose in
  /// the app. Null follows the system, or Klaku blue.
  final Color? accent;

  /// Whether the app's window is to be clear where nothing is drawn, for
  /// its frosted surfaces, a [KSidebar], to let the desktop through: where
  /// the compositor blurs what is behind ([AppWindow.makeSeeThrough]); an
  /// opaque window elsewhere. See [KApp.seeThrough].
  final bool seeThrough;

  /// Wraps what the app shows, under the theme: for what every page needs,
  /// such as a text scale.
  final TransitionBuilder? builder;

  final GlobalKey<NavigatorState>? navigatorKey;
  final RouteFactory? onGenerateRoute;
  final Locale? locale;
  final Iterable<LocalizationsDelegate<dynamic>>? localizationsDelegates;
  final Iterable<Locale> supportedLocales;

  /// Where the system's appearance comes from: the platform's, unless a
  /// test gives its own.
  final AppearanceSource? appearance;

  /// Where Klaku's own settings come from ([KlakuSettings]): the
  /// platform's, unless a test gives its own.
  final SettingsSource? settings;

  @override
  State<KlakuApp> createState() => _KlakuAppState();
}

class _KlakuAppState extends State<KlakuApp> {
  StreamSubscription<SystemAppearance>? _watching;
  StreamSubscription<KlakuSettings>? _following;
  var _system = SystemAppearance.none;
  var _settings = KlakuSettings.defaults;

  /// Whether the window was made see-through: asked once, as it is made so.
  late final _seeThrough = widget.seeThrough && AppWindow.current.makeSeeThrough();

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
    if (oldWidget.appearance != widget.appearance) {
      _watching?.cancel();
      _watch();
    }
    if (oldWidget.settings != widget.settings) {
      _following?.cancel();
      _follow();
    }
  }

  void _watch() {
    _watching = (widget.appearance ?? AppearanceSource.platform()).watch().listen((system) {
      if (mounted && system != _system) setState(() => _system = system);
    });
  }

  void _follow() {
    _following = (widget.settings ?? SettingsSource.platform()).watch().listen((settings) {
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

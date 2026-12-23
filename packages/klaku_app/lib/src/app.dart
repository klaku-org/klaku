import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'agent_confirm.dart';
import 'appearance.dart';
import 'platform.dart';
import 'settings.dart';

/// A Klaku app's root widget: the design system's [KApp], opened to agents
/// under [id], using the accent and contrast the user set for their system, and
/// applying Klaku's own settings ([KlakuPrefs]), updating as any of them
/// change.
///
/// Everything else is handled by [KApp]: the theme follows the system
/// brightness unless [themeMode] overrides it, and the density follows the
/// platform.
///
/// {@category App}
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
    this.commands = const [],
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

  /// The platform the app was given, whose appearance, settings and window it
  /// follows. Without one, as in a test, it follows the system's appearance,
  /// which under `flutter test` reports nothing, and keeps Klaku's settings
  /// in memory.
  final KlakuPlatform? platform;

  /// What the app can do whatever screen is open, by name, for agents; and
  /// Klaku's settings, as commands, besides.
  final List<AppCommand> commands;

  @override
  State<KlakuApp> createState() => _KlakuAppState();
}

class _KlakuAppState extends State<KlakuApp> {
  StreamSubscription<SystemAppearance>? _watching;
  var _system = SystemAppearance.none;

  /// The platform of an app given none, as in a test: the system's appearance,
  /// and Klaku's settings in memory, shared by every such app in the process.
  static final _fallback = KlakuPlatform.memory(
    'klaku',
    appearance: AppearanceSource.platform(),
    window: AppWindow.current,
  );

  KlakuPlatform get _platform => widget.platform ?? _fallback;

  /// Whether the window was made transparent. Evaluated once, when it's made
  /// so.
  late final _seeThrough = widget.seeThrough && _platform.window.makeSeeThrough();

  @override
  void initState() {
    super.initState();
    // Once a process, whatever is built again.
    KlakuAgent.listen(widget.id);
    _watch();
    CommandRegistry.instance.add(
      this,
      [...widget.commands, ..._platform.settings.commands()],
      confirm: (command) async {
        // Under the navigator, where a dialog can open.
        final context = _navigator.currentState?.overlay?.context;
        return context != null && await confirmForAgent(context, command);
      },
    );
  }

  late final _navigator = widget.navigatorKey ?? GlobalKey<NavigatorState>();

  @override
  void didUpdateWidget(KlakuApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.platform != widget.platform) {
      _watching?.cancel();
      _watch();
    }
  }

  void _watch() {
    _watching = _platform.appearance.watch().listen((system) {
      if (mounted && system != _system) setState(() => _system = system);
    });
  }

  @override
  void dispose() {
    _watching?.cancel();
    CommandRegistry.instance.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _platform.settings.watch(KlakuPrefs.transparency),
    builder: (context, transparency, _) => _app(transparency),
  );

  Widget _app(bool transparency) => KApp(
    home: widget.home,
    title: widget.title,
    themeMode: widget.themeMode,
    density: widget.density,
    accent: widget.accent ?? _system.accent,
    // High where the portal asks; otherwise KApp asks Flutter.
    contrast: _system.highContrast ? KContrast.high : null,
    transparency: transparency,
    seeThrough: _seeThrough,
    builder: widget.builder,
    navigatorKey: _navigator,
    onGenerateRoute: widget.onGenerateRoute,
    locale: widget.locale,
    localizationsDelegates: widget.localizationsDelegates,
    supportedLocales: widget.supportedLocales,
  );
}

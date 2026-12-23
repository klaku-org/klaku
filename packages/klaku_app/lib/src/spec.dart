import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'app.dart';
import 'capability.dart';
import 'platform.dart';

/// A Klaku app, described once: what it is called, what it needs, how its
/// services are made, and its first screen for each way it is started. Its
/// own `main` runs it with [runKlakuApp]; a host such as the web desktop
/// builds it with [app]; agents and a launcher read who it is.
///
/// [E] is the app's environment: the services only it needs, made from the
/// platform by [environment].
///
/// {@category App}
@immutable
class KlakuAppSpec<E> {
  const KlakuAppSpec({
    required this.id,
    required this.appId,
    required this.title,
    required this.environment,
    required this.entries,
    this.uses = const {},
    this.commands,
    this.strings,
    this.size,
    this.density,
    this.seeThrough = false,
  });

  /// The app's Klaku name, such as `files`: its folders, and how agents find
  /// it.
  final String id;

  /// The app's reverse-DNS id, such as `org.klaku.Files`: its runner's and
  /// its host's.
  final String appId;

  /// The app's name, such as `Klaku Files`, shown in the task switcher.
  final String title;

  /// What the app needs beyond what every app gets from its platform. See
  /// [Capability].
  final Set<Capability> uses;

  /// What the app can do whatever screen is open, by name, made from its
  /// environment, such as its settings' commands ([Prefs.commands]). A
  /// screen's own are its view model's.
  final List<AppCommand> Function(E environment)? commands;

  /// The delegate of the app's own words, which `flutter gen-l10n` makes
  /// from its `lib/l10n`.
  final LocalizationsDelegate<Object?>? strings;

  /// The size a new window opens at, in logical pixels, where the app
  /// chooses it.
  final Size? size;

  /// See [KlakuApp.density].
  final KDensity? density;

  /// See [KlakuApp.seeThrough].
  final bool seeThrough;

  /// Makes the app's services for [platform], choosing them by its kind and
  /// [KlakuPlatform.uses].
  final Future<E> Function(KlakuPlatform platform) environment;

  /// The app's root for each Dart entry point: `main`, and second ones such
  /// as Files' `homeMain`, which Android starts in an engine of its own.
  final Map<String, AppRoot Function(AppStart<E> start)> entries;

  /// The app as a widget, started at [entry] on [platform] with [environment]
  /// made for it, at [density] if given.
  Widget app(KlakuPlatform platform, E environment, {String entry = 'main', KDensity? density}) {
    final root = entries[entry];
    if (root == null) throw ArgumentError.value(entry, 'entry', '$id has no such entry');
    final commands = this.commands?.call(environment) ?? const [];
    return switch (root(AppStart(platform: platform, environment: environment))) {
      AppHome(:final home, :final builder) => KlakuApp(
        id: id,
        title: title,
        platform: platform,
        density: density ?? this.density,
        seeThrough: seeThrough,
        builder: builder,
        commands: commands,
        localizationsDelegates: [?strings],
        home: home,
      ),
      AppRoutes(:final onGenerateRoute, :final navigatorKey, :final builder) => KlakuApp(
        id: id,
        title: title,
        platform: platform,
        density: density ?? this.density,
        seeThrough: seeThrough,
        builder: builder,
        commands: commands,
        localizationsDelegates: [?strings],
        onGenerateRoute: onGenerateRoute,
        navigatorKey: navigatorKey,
      ),
    };
  }
}

/// Where and how an app was started, which its entries build from.
///
/// {@category App}
@immutable
class AppStart<E> {
  const AppStart({required this.platform, required this.environment});

  final KlakuPlatform platform;
  final E environment;

  /// The window the app fills.
  AppWindow get window => platform.window;
}

/// An app's first screen, or its routes with a navigator it keeps a key to.
/// Either may wrap every screen with [builder], such as in a gate that asks
/// for an access the app needs first ([AskForAccess]).
///
/// {@category App}
@immutable
sealed class AppRoot {
  const AppRoot({this.builder});

  const factory AppRoot.home(Widget home, {TransitionBuilder? builder}) = AppHome;

  const factory AppRoot.routes({
    required RouteFactory onGenerateRoute,
    GlobalKey<NavigatorState>? navigatorKey,
    TransitionBuilder? builder,
  }) = AppRoutes;

  /// See [KlakuApp.builder].
  final TransitionBuilder? builder;
}

/// An app that starts at one screen.
///
/// {@category App}
class AppHome extends AppRoot {
  const AppHome(this.home, {super.builder});

  final Widget home;
}

/// An app whose screens are routes, from the first one on.
///
/// {@category App}
class AppRoutes extends AppRoot {
  const AppRoutes({required this.onGenerateRoute, this.navigatorKey, super.builder});

  final RouteFactory onGenerateRoute;
  final GlobalKey<NavigatorState>? navigatorKey;
}

/// Runs [spec] at [entry]: on the platform this process runs on unless given
/// [platform], with its environment made for it, at [density] if given. On the
/// web, right-click becomes the app's own, not the browser's.
///
/// {@category App}
Future<void> runKlakuApp<E>(
  KlakuAppSpec<E> spec, {
  String entry = 'main',
  KlakuPlatform? platform,
  KDensity? density,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) await BrowserContextMenu.disableContextMenu();
  final on = platform ?? await KlakuPlatform.current(spec.id, uses: spec.uses);
  runApp(spec.app(on, await spec.environment(on), entry: entry, density: density));
}

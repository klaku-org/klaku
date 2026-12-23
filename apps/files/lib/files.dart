/// Klaku Files, described once for its own runner and for a shell that hosts
/// it in a window it draws.
library;

import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'src/data/services/environment.dart';
import 'src/data/services/native_environment.dart';
import 'src/data/services/storage_access.dart';
import 'src/ui/access/storage_access_view.dart';
import 'src/ui/folder/folder_page.dart';
import 'src/ui/folder/folder_view_model.dart';
import 'src/ui/home/home_page.dart';
import 'src/ui/home/home_view_model.dart';
import 'src/ui/window/files_window_page.dart';

export 'src/data/services/environment.dart' show FilesEnvironment;
export 'src/data/services/opener.dart' show OpenFailure, Opener;
export 'src/ui/folder/folder_view_model.dart' show FolderViewModel;

/// Klaku Files. On Linux, a window opened at the home folder. On Android, one
/// page per folder of shared storage, once Android gives all-files access,
/// and at `homeMain`, which `HomeActivity` starts in its own engine, the
/// phone's home screen, showing the desktop folder. On the web, a window over
/// an in-memory home, opened at its desktop.
final filesApp = KlakuAppSpec<FilesEnvironment>(
  id: 'files',
  appId: 'org.klaku.Files',
  title: 'Klaku Files',
  uses: const {Capability.sharedStorage, Capability.installedApps, Capability.wallpaper},
  size: const Size(860, 560),
  seeThrough: true,
  environment: filesEnvironment,
  entries: {'main': _files, 'homeMain': _home},
);

AppRoot _files(AppStart<FilesEnvironment> start) {
  final environment = start.environment;
  switch (environment.layout) {
    case FilesLayout.window:
      return AppRoot.home(
        FilesWindowPage(
          viewModel: FolderViewModel(environment, at: environment.opensAt),
          window: start.window,
        ),
      );
    case FilesLayout.pages:
      // A folder opened from home after takes the place of the pages open.
      final navigator = GlobalKey<NavigatorState>();
      environment.folderRequests.listen(
        (path) => navigator.currentState?.pushAndRemoveUntil(FolderPage.route(environment, path), (_) => false),
      );
      return AppRoot.routes(
        navigatorKey: navigator,
        // A folder's page first, as each after it is, so the trail finds it.
        onGenerateRoute: (_) => FolderPage.route(environment, environment.opensAt),
        builder: (context, pages) => _withAccess(environment, pages!),
      );
  }
}

AppRoot _home(AppStart<FilesEnvironment> start) => AppRoot.home(
  HomePage(viewModel: HomeViewModel(start.environment)),
  builder: (context, home) => _withAccess(start.environment, home!),
);

/// [child] once Files has the access it needs, if it needs one.
Widget _withAccess(FilesEnvironment environment, Widget child) => switch (environment.access) {
  null => child,
  final access => AskForAccess(
    granted: access.granted,
    hasAccess: access.hasAccess,
    ask: access.ask,
    builder: (_, onAsk) => StorageAccessView(onAllow: onAsk),
    child: child,
  ),
};

/// Files' root in a window: the app, the window's page, and the window it
/// fills. The web desktop hosts it, until it hosts [filesApp].
class KlakuFilesApp extends StatelessWidget {
  const KlakuFilesApp({
    required this.viewModel,
    this.window = const FramedWindow(),
    this.platform,
    this.density,
    this.seeThrough = false,
    super.key,
  });

  final FolderViewModel viewModel;

  /// The window Files fills. If frameless, it draws its own frame.
  final AppWindow window;

  /// The platform Files runs on, whose window it fills. Without one, Files
  /// fills [window]. See [KlakuApp.platform].
  final KlakuPlatform? platform;

  /// See [KlakuApp.density].
  final KDensity? density;

  /// See [KlakuApp.seeThrough].
  final bool seeThrough;

  @override
  Widget build(BuildContext context) => KlakuApp(
    id: 'files',
    title: 'Klaku Files',
    platform: platform,
    density: density,
    seeThrough: seeThrough,
    home: FilesWindowPage(viewModel: viewModel, window: platform?.window ?? window),
  );
}

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'src/data/services/android_storage.dart';
import 'src/data/services/environment.dart';
import 'src/data/services/native_environment.dart';
import 'src/ui/access/storage_access_view.dart';
import 'src/ui/folder/folder_page.dart';
import 'src/ui/folder/folder_view_model.dart';
import 'src/ui/home/home_page.dart';
import 'src/ui/home/home_view_model.dart';
import 'src/ui/window/files_window_page.dart';

/// The file manager. On Linux, a window opened at the home folder. On Android,
/// one page per folder of shared storage, once Android grants access, launched
/// from the home screen like any other app. The web demo is `main_web.dart`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (defaultTargetPlatform == TargetPlatform.android) {
    return _runAndroid((environment, storage) async {
      // At the folder opened from home, if it was; a folder opened from
      // home after takes the place of the pages open.
      final first = await storage.folder() ?? environment.home;
      final navigator = GlobalKey<NavigatorState>();
      storage.folders.listen(
        (path) => navigator.currentState?.pushAndRemoveUntil(FolderPage.route(environment, path), (_) => false),
      );
      runApp(
        KlakuApp(
          id: 'files',
          title: 'Klaku Files',
          density: KDensity.comfortable,
          navigatorKey: navigator,
          // A folder's page first, as each after it is, so the trail finds it.
          onGenerateRoute: (_) => FolderPage.route(environment, first),
        ),
      );
    });
  }
  final viewModel = FolderViewModel(desktopEnvironment());
  runApp(
    KlakuApp(
      id: 'files',
      title: 'Klaku Files',
      seeThrough: true,
      home: FilesWindowPage(viewModel: viewModel, window: AppWindow.current),
    ),
  );
  await viewModel.start();
}

/// The phone's home screen, showing the desktop folder, which `HomeActivity`
/// starts in its own engine.
@pragma('vm:entry-point')
Future<void> homeMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _runAndroid((environment, _) async {
    final home = HomeViewModel(environment);
    runApp(
      KlakuApp(
        id: 'files',
        title: 'Klaku Files',
        density: KDensity.comfortable,
        home: HomePage(viewModel: home),
      ),
    );
    await home.start();
  });
}

/// Runs [run] over shared storage, first asking Android for access if it hasn't
/// been granted.
Future<void> _runAndroid(Future<void> Function(FilesEnvironment environment, AndroidStorage storage) run) async {
  final storage = await AndroidStorage.connect();
  final environment = androidEnvironment(storage);
  if (await storage.hasAccess()) return run(environment, storage);
  runApp(
    KlakuApp(
      id: 'files',
      title: 'Klaku Files',
      home: AskForAccess(
        hasAccess: storage.hasAccess,
        ask: storage.askForAccess,
        onGranted: () => run(environment, storage),
        builder: (_, onAsk) => StorageAccessView(onAllow: onAsk),
      ),
    ),
  );
}

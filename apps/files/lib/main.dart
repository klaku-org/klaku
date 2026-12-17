import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'src/data/services/android_storage.dart';
import 'src/data/services/environment.dart';
import 'src/data/services/native_environment.dart';
import 'src/ui/access/storage_access_page.dart';
import 'src/ui/folder/folder_page.dart';
import 'src/ui/folder/folder_view_model.dart';
import 'src/ui/home/home_page.dart';
import 'src/ui/home/home_view_model.dart';
import 'src/ui/window/files_window_page.dart';

/// The file manager. On Linux, a window over the home. On Android, a page
/// for each folder of shared storage, once Android allows it; an app on
/// the phone's home like any other. The web demo is `main_web.dart`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (defaultTargetPlatform == TargetPlatform.android) {
    return _runAndroid((environment) async {
      runApp(KlakuApp(
        id: 'files',
        title: 'Klaku Files',
        density: KDensity.comfortable,
        // A folder's page first, as each after it is, so the trail finds it.
        onGenerateRoute: (_) => FolderPage.route(environment, environment.home),
      ));
    });
  }
  final viewModel = FolderViewModel(desktopEnvironment());
  runApp(KlakuApp(id: 'files', title: 'Klaku Files', home: FilesWindowPage(viewModel: viewModel, window: AppWindow.current)));
  await viewModel.start();
}

/// The phone's home screen, the desktop folder, which `HomeActivity` starts
/// over an engine of its own.
@pragma('vm:entry-point')
Future<void> homeMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _runAndroid((environment) async {
    final home = HomeViewModel(environment);
    runApp(KlakuApp(id: 'files', title: 'Klaku Files', density: KDensity.comfortable, home: HomePage(viewModel: home)));
    await home.start();
  });
}

/// [run] over shared storage, once Android allows it, asked for first.
Future<void> _runAndroid(Future<void> Function(FilesEnvironment environment) run) async {
  final storage = await AndroidStorage.connect();
  final environment = androidEnvironment(storage);
  if (await storage.hasAccess()) return run(environment);
  runApp(KlakuApp(id: 'files', title: 'Klaku Files', home: StorageAccessPage(hasAccess: storage.hasAccess, askForAccess: storage.askForAccess, onGranted: () => run(environment))));
}

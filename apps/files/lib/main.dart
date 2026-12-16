import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'src/data/services/android_storage.dart';
import 'src/data/services/native_environment.dart';
import 'src/ui/access/storage_access_page.dart';
import 'src/ui/folder/folder_page.dart';
import 'src/ui/folder/folder_view_model.dart';
import 'src/ui/window/files_window_page.dart';

/// On Linux, a window over the home. On Android, a page for each folder,
/// over shared storage, once Android allows it. The web demo is
/// `main_web.dart`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (defaultTargetPlatform == TargetPlatform.android) return _runAndroid();
  final viewModel = FolderViewModel(desktopEnvironment());
  runApp(KlakuApp(id: 'files', title: 'Klaku Files', home: FilesWindowPage(viewModel: viewModel, window: AppWindow.current)));
  await viewModel.start();
}

Future<void> _runAndroid() async {
  final storage = await AndroidStorage.connect();
  final environment = androidEnvironment(storage);
  void run() => runApp(KlakuApp(id: 'files', title: 'Klaku Files', density: KDensity.comfortable, home: FolderPage(environment: environment, path: environment.home)));
  if (await storage.hasAccess()) return run();
  runApp(KlakuApp(id: 'files', title: 'Klaku Files', home: StorageAccessPage(hasAccess: storage.hasAccess, askForAccess: storage.askForAccess, onGranted: run)));
}

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'files.dart';

/// The web demo: Files in a window, over an in-memory home folder with some
/// sample files. Nothing done here leaves the page, and nothing persists.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Right-click is a thing's menu, not the browser's.
  await BrowserContextMenu.disableContextMenu();
  final viewModel = FolderViewModel(await FilesEnvironment.sample());
  runApp(KlakuFilesApp(viewModel: viewModel, density: KDensity.compact));
  await viewModel.start();
  await viewModel.go('${viewModel.environment.home}/Desktop');
}

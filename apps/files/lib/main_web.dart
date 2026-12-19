import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'src/data/services/environment.dart';
import 'src/ui/folder/folder_view_model.dart';
import 'src/ui/window/files_window_page.dart';

/// The web demo: Files in a window, over an in-memory home folder with some
/// sample files. Nothing done here leaves the page, and nothing persists.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Right-click is a thing's menu, not the browser's.
  await BrowserContextMenu.disableContextMenu();
  final viewModel = FolderViewModel(await FilesEnvironment.sample());
  runApp(
    KlakuApp(
      id: 'files',
      title: 'Klaku Files',
      density: KDensity.compact,
      home: FilesWindowPage(viewModel: viewModel),
    ),
  );
  await viewModel.start();
  await viewModel.go('${viewModel.environment.home}/Desktop');
}

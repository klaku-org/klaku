import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_window/klaku_window.dart';

import 'src/data/services/environment.dart';
import 'src/data/services/native_environment.dart';
import 'src/ui/folder/folder_view_model.dart';
import 'src/ui/window/files_window_page.dart';

/// On Linux, a window over the home. Elsewhere, until Files has its pages
/// on a phone, the same window over a home kept in memory.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final linux = !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;
  final environment = linux ? desktopEnvironment() : await FilesEnvironment.sample();
  final viewModel = FolderViewModel(environment);
  runApp(KlakuApp(id: 'files', title: 'Klaku Files', home: FilesWindowPage(viewModel: viewModel, window: AppWindow.current)));
  await viewModel.start();
}

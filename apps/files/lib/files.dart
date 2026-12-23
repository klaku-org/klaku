/// Klaku Files in a window, as one widget, for its own runner and for a shell
/// that hosts it in a window it draws.
library;

import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'src/ui/folder/folder_view_model.dart';
import 'src/ui/window/files_window_page.dart';

export 'src/data/services/environment.dart' show FilesEnvironment;
export 'src/data/services/opener.dart' show OpenFailure, Opener;
export 'src/ui/folder/folder_view_model.dart' show FolderViewModel;

/// Files' root in a window: the app, the window's page, and the window it
/// fills.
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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_calculator/calculator.dart';
import 'package:klaku_files/files.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'src/data/services/environment.dart';
import 'src/data/services/hosted_source.dart';
import 'src/ui/desktop/desktop_page.dart';
import 'src/ui/desktop/desktop_view_model.dart';

/// The desktop in a web page: the shell over Klaku's apps, each in a window it
/// hosts, over an in-memory home folder. Nothing done here leaves the page, and
/// nothing persists.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Right-click is the apps' menu, not the browser's.
  await BrowserContextMenu.disableContextMenu();

  final files = FolderViewModel(await FilesEnvironment.sample());
  final windows = HostedSource();
  final desktop = DesktopViewModel(DesktopEnvironment(windows: windows));
  windows
    ..open(
      HostedApp(
        appId: 'org.klaku.Files',
        title: 'Files',
        size: const Size(860, 560),
        build: (window) => KlakuFilesApp(viewModel: files, window: window, density: KDensity.compact),
      ),
    )
    ..open(
      HostedApp(
        appId: 'org.klaku.Calculator',
        title: 'Calculator',
        size: const Size(340, 520),
        build: (window) => KlakuCalculatorApp(viewModel: CalculatorViewModel(), window: window),
      ),
    );
  runApp(
    KlakuApp(
      id: 'desktop',
      title: 'Klaku Desktop',
      density: KDensity.compact,
      home: DesktopPage(viewModel: desktop, content: windows.content),
    ),
  );
  await files.start();
  await files.go('${files.environment.home}/Desktop');
}

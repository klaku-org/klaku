import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../desktop.dart';
import 'data/services/environment.dart';
import 'data/services/hosted_source.dart';

/// Runs the desktop in a web page, each of [apps] open in a window it hosts in
/// its own tree, on the desktop's platform made the app's own. Nothing done
/// there leaves the page, and nothing persists.
Future<void> runWebDesktop(List<KlakuAppSpec<Object?>> apps) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Right-click is the apps' menu, not the browser's.
  await BrowserContextMenu.disableContextMenu();

  final platform = await KlakuPlatform.current(desktopApp.id, uses: desktopApp.uses);
  final windows = HostedSource();
  final environment = DesktopEnvironment(windows: windows, content: windows.content);
  runApp(desktopApp.app(platform, environment, density: KDensity.compact));
  for (final app in apps) {
    windows.open(await HostedApp.fromSpec(app, platform, density: KDensity.compact));
  }
}

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'data/services/environment.dart';
import 'data/services/hosted_source.dart';
import 'ui/desktop/desktop_page.dart';
import 'ui/desktop/desktop_view_model.dart';

/// Runs the desktop in a web page, its windows Klaku's apps hosted in its own
/// tree, which [open] opens on the [HostedSource] it is given. Nothing done
/// there leaves the page, and nothing persists.
Future<void> runWebDesktop(Future<void> Function(HostedSource windows) open) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Right-click is the apps' menu, not the browser's.
  await BrowserContextMenu.disableContextMenu();

  final windows = HostedSource();
  final desktop = DesktopViewModel(DesktopEnvironment(windows: windows));
  runApp(
    KlakuApp(
      id: 'desktop',
      title: 'Klaku Desktop',
      density: KDensity.compact,
      home: windows.host(DesktopPage(viewModel: desktop, content: windows.content)),
    ),
  );
  await open(windows);
}

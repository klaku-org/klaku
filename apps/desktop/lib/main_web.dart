import 'package:flutter/widgets.dart';
import 'package:klaku_calculator/calculator.dart';

import 'src/data/services/hosted_source.dart';
import 'src/web_apps.dart';
import 'src/web_desktop.dart';

/// The desktop in a web page: the shell over Klaku's apps, each in a window it
/// hosts, Files and Notes over one in-memory home.
Future<void> main() => runWebDesktop((windows) async {
  final files = await openFilesAndNotes(windows);
  windows.open(
    HostedApp(
      appId: 'org.klaku.Calculator',
      title: 'Calculator',
      size: const Size(340, 520),
      build: (window) => KlakuCalculatorApp(viewModel: CalculatorViewModel(), window: window),
    ),
  );
  await files.start();
  await files.go('${files.environment.home}/Desktop');
});

import 'package:flutter/widgets.dart';
import 'package:klaku_calculator/calculator.dart';
import 'package:klaku_files/files.dart';
import 'package:klaku_notes/notes.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'src/data/services/hosted_source.dart';
import 'src/web_desktop.dart';

/// The desktop in a web page: the shell over Klaku's apps, each in a window it
/// hosts, over an in-memory home folder and sample notes.
Future<void> main() => runWebDesktop((windows) async {
  final files = FolderViewModel(await FilesEnvironment.sample());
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
  windows.run(await sampleNotesApp(windows.platform('org.klaku.Notes')));
  await files.start();
  await files.go('${files.environment.home}/Desktop');
});

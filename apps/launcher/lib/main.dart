import 'package:file/local.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'src/data/repositories/app_catalog.dart';
import 'src/data/repositories/start_store.dart';
import 'src/data/services/android_app_source.dart';
import 'src/data/services/app_source.dart';
import 'src/data/services/home_button.dart';
import 'src/data/services/launcher_dir.dart';
import 'src/data/services/sample_app_source.dart';
import 'src/data/services/start_file.dart';
import 'src/ui/home/home_page.dart';
import 'src/ui/home/home_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The phone's apps and Home button on Android; anywhere else, a sample to
  // work against.
  final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final AppSource source = android ? AndroidAppSource() : SampleAppSource();
  final HomeButton home = android ? AndroidHomeButton() : const NoHomeButton();
  final dir = await launcherDir(android: android);
  final viewModel = HomeViewModel(
    catalog: AppCatalog(source),
    start: StartStore(StartFile(const LocalFileSystem().file('$dir/start.json'))),
    home: home,
  )..load();
  runApp(KlakuApp(id: 'launcher', title: 'Klaku Launcher', home: HomePage(viewModel: viewModel)));
  WidgetsBinding.instance.addPostFrameCallback((_) => source.firstFrameDrawn());
}

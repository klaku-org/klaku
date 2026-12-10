import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'src/data/services/android_app_source.dart';
import 'src/data/services/app_source.dart';
import 'src/data/services/sample_app_source.dart';
import 'src/ui/home/home_page.dart';
import 'src/ui/home/home_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // The phone's apps on Android; anywhere else, a sample to work against.
  final AppSource source = !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? AndroidAppSource() : SampleAppSource();
  final viewModel = HomeViewModel(source: source)..load();
  // Back at home after another app, the apps may have changed: one installed,
  // one gone.
  AppLifecycleListener(onResume: viewModel.load);
  runApp(KlakuApp(title: 'Klaku Launcher', home: HomePage(viewModel: viewModel)));
  WidgetsBinding.instance.addPostFrameCallback((_) => source.firstFrameDrawn());
}

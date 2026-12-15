import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'src/data/services/native_environment.dart';
import 'src/ui/home/home_page.dart';
import 'src/ui/home/home_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The phone's apps and Home button on Android; anywhere else, a sample to
  // work against.
  final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final environment = android ? await androidEnvironment() : await desktopEnvironment();
  final viewModel = HomeViewModel.over(environment)..load();
  runApp(KlakuApp(id: 'launcher', title: 'Klaku Launcher', home: HomePage(viewModel: viewModel)));
  WidgetsBinding.instance.addPostFrameCallback((_) => environment.apps.firstFrameDrawn());
}

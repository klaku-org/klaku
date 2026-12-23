import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'src/data/services/native_environment.dart';
import 'src/ui/desktop/desktop_page.dart';
import 'src/ui/desktop/desktop_view_model.dart';

/// Runs the desktop shell: inside the compositor it shows real program windows;
/// run as a standalone app it shows invented ones.
Future<void> main() async {
  // The compositor is connected to before the app runs.
  WidgetsFlutterBinding.ensureInitialized();
  final platform = await KlakuPlatform.current('desktop');
  final environment = await nativeEnvironment(platform);
  runApp(
    KlakuApp(
      id: 'desktop',
      title: 'Klaku Desktop',
      platform: platform,
      home: DesktopPage(viewModel: DesktopViewModel(environment)),
    ),
  );
}

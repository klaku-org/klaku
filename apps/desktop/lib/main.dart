import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'src/data/services/native_environment.dart';
import 'src/ui/desktop/desktop_page.dart';
import 'src/ui/desktop/desktop_view_model.dart';

/// The desktop: in the compositor, the windows of the programs on it; as
/// an app of its own, invented ones.
void main() {
  // The compositor's channels are opened before the app runs.
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    KlakuApp(
      id: 'desktop',
      title: 'Klaku Desktop',
      home: DesktopPage(viewModel: DesktopViewModel(nativeEnvironment())),
    ),
  );
}

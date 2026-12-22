import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_window/klaku_window.dart';

import 'src/data/services/native_environment.dart';
import 'src/ui/connect_view_model.dart';
import 'src/ui/devices/devices_page.dart';

/// On a phone, the app starts the service and shows it; on the desktop, it
/// shows the `klaku-connect` daemon.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final environment = defaultTargetPlatform == TargetPlatform.android ? androidEnvironment() : desktopEnvironment();
  runApp(
    KlakuApp(
      id: 'connect',
      title: 'Klaku Connect',
      home: DevicesPage(viewModel: ConnectViewModel(environment), window: AppWindow.current),
    ),
  );
}

import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'src/data/services/native_environment.dart';
import 'src/ui/connect_view_model.dart';
import 'src/ui/devices/devices_page.dart';

/// On a phone, the app starts the service and shows it; on the desktop, it
/// shows the `klaku-connect` daemon.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final platform = await KlakuPlatform.current('connect');
  runApp(
    KlakuApp(
      id: 'connect',
      title: 'Klaku Connect',
      platform: platform,
      home: DevicesPage(viewModel: ConnectViewModel(connectEnvironment(platform)), window: platform.window),
    ),
  );
}

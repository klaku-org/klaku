/// Klaku Connect, described once.
library;

import 'package:klaku_app/klaku_app.dart';

import 'src/data/services/environment.dart';
import 'src/data/services/native_environment.dart';
import 'src/l10n/generated/connect_strings.dart';
import 'src/ui/connect_view_model.dart';
import 'src/ui/devices/devices_page.dart';

/// Klaku Connect: on a phone it runs the service and shows it; on the desktop
/// it shows the `klaku-connect` daemon.
final connectApp = KlakuAppSpec<ConnectEnvironment>(
  id: 'connect',
  appId: 'org.klaku.Connect',
  title: 'Klaku Connect',
  uses: const {Capability.connect, Capability.camera},
  environment: connectEnvironment,
  strings: ConnectStrings.delegate,
  entries: {
    'main': (start) => AppRoot.home(DevicesPage(viewModel: ConnectViewModel(start.environment), window: start.window)),
  },
);

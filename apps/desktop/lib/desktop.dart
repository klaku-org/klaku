/// Klaku Desktop, described once.
library;

import 'package:klaku_app/klaku_app.dart';

import 'src/data/services/environment.dart';
import 'src/data/services/native_environment.dart'
    if (dart.library.js_interop) 'src/data/services/web_environment.dart';
import 'src/l10n/generated/desktop_strings.dart';
import 'src/ui/desktop/desktop_page.dart';
import 'src/ui/desktop/desktop_view_model.dart';

/// Klaku Desktop, the desktop environment's shell: inside the compositor it
/// shows real program windows; run as a standalone app it shows invented
/// ones; on the web, Klaku's apps hosted in its own tree (`runWebDesktop`).
final desktopApp = KlakuAppSpec<DesktopEnvironment>(
  id: 'desktop',
  appId: 'org.klaku.Desktop',
  title: 'Klaku Desktop',
  uses: const {Capability.windows},
  environment: nativeEnvironment,
  strings: DesktopStrings.delegate,
  entries: {
    'main': (start) =>
        AppRoot.home(DesktopPage(viewModel: DesktopViewModel(start.environment), content: start.environment.content)),
  },
);

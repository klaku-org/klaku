/// Klaku Calculator, described once for its own runner and for a shell that
/// hosts it in a window it draws.
library;

import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_window/klaku_window.dart';

import 'src/ui/calculator/calculator_page.dart';
import 'src/ui/calculator/calculator_view_model.dart';

export 'src/ui/calculator/calculator_view_model.dart' show CalculatorViewModel;

/// Klaku Calculator. It has no services of its own, so no environment.
final calculatorApp = KlakuAppSpec<void>(
  id: 'calculator',
  appId: 'org.klaku.Calculator',
  title: 'Klaku Calculator',
  size: const Size(340, 520),
  environment: (_) async {},
  entries: {'main': (start) => AppRoot.home(CalculatorPage(viewModel: CalculatorViewModel(), window: start.window))},
);

/// The calculator's root: the app, its page, and the window it fills.
class KlakuCalculatorApp extends StatelessWidget {
  const KlakuCalculatorApp({required this.viewModel, this.window = const FramedWindow(), this.platform, super.key});

  final CalculatorViewModel viewModel;

  /// The window the calculator fills. If frameless, it draws its own frame.
  final AppWindow window;

  /// The platform the calculator runs on, whose window it fills. Without
  /// one, it fills [window]. See [KlakuApp.platform].
  final KlakuPlatform? platform;

  @override
  Widget build(BuildContext context) => KlakuApp(
    id: 'calculator',
    title: 'Klaku Calculator',
    platform: platform,
    home: CalculatorPage(viewModel: viewModel, window: platform?.window ?? window),
  );
}

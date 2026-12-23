/// Klaku Calculator, described once for its own runner and for a shell that
/// hosts it in a window it draws.
library;

import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'src/l10n/generated/calculator_strings.dart';
import 'src/ui/calculator/calculator_page.dart';
import 'src/ui/calculator/calculator_view_model.dart';

/// Klaku Calculator. It has no services of its own, so no environment.
final calculatorApp = KlakuAppSpec<void>(
  id: 'calculator',
  appId: 'org.klaku.Calculator',
  title: 'Klaku Calculator',
  size: const Size(340, 520),
  environment: (_) async {},
  strings: CalculatorStrings.delegate,
  entries: {'main': (start) => AppRoot.home(CalculatorPage(viewModel: CalculatorViewModel(), window: start.window))},
);

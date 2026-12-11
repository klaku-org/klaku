import 'package:flutter/widgets.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'src/ui/calculator/calculator_page.dart';
import 'src/ui/calculator/calculator_view_model.dart';

void main() {
  runApp(
    KlakuApp(
      title: 'Klaku Calculator',
      home: CalculatorPage(viewModel: CalculatorViewModel(), window: AppWindow.current),
    ),
  );
  KlakuAgent.listen('calculator');
}

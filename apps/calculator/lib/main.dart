import 'package:flutter/widgets.dart';
import 'package:klaku_window/klaku_window.dart';

import 'calculator.dart';

void main() {
  runApp(KlakuCalculatorApp(viewModel: CalculatorViewModel(), window: AppWindow.current));
}

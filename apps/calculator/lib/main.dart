import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'calculator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final platform = await KlakuPlatform.current('calculator');
  runApp(KlakuCalculatorApp(viewModel: CalculatorViewModel(), platform: platform));
}

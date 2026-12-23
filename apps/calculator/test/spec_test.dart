import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_app/testing.dart';
import 'package:klaku_calculator/calculator.dart';

void main() => testAppSpec(calculatorApp, kinds: PlatformKind.values.toSet());

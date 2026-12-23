import 'package:klaku_calculator/calculator.dart';
import 'package:klaku_files/files.dart';

import 'src/web_desktop.dart';

/// The desktop in a web page: the shell over Klaku's apps, each in a window it
/// hosts, Files over an in-memory home.
Future<void> main() => runWebDesktop([filesApp, calculatorApp]);

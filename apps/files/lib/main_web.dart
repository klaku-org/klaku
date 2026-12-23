import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'files.dart';

/// The web demo: Files in a window, over an in-memory home folder with some
/// sample files. Nothing done here leaves the page, and nothing persists.
void main() => runKlakuApp(filesApp, density: KDensity.compact);

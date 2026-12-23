import 'package:klaku_app/klaku_app.dart';

import 'files.dart';

void main() => runKlakuApp(filesApp);

/// The phone's home screen, which `HomeActivity` starts in its own engine.
@pragma('vm:entry-point')
Future<void> homeMain() => runKlakuApp(filesApp, entry: 'homeMain');

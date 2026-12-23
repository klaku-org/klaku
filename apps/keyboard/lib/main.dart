import 'package:klaku_app/klaku_app.dart';

import 'keyboard.dart';

void main() => runKlakuApp(keyboardApp);

/// The keyboard itself, run by Android's `KeyboardService` in its own engine.
@pragma('vm:entry-point')
Future<void> keyboardMain() => runKlakuApp(keyboardApp, entry: 'keyboardMain');

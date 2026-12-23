import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_app/testing.dart';
import 'package:klaku_keyboard/keyboard.dart';

void main() => testAppSpec(keyboardApp, kinds: {PlatformKind.linux, PlatformKind.web});

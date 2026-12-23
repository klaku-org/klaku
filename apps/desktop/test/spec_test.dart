import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_app/testing.dart';
import 'package:klaku_desktop/desktop.dart';

void main() => testAppSpec(desktopApp, kinds: {PlatformKind.linux});

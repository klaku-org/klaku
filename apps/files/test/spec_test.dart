import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_app/testing.dart';
import 'package:klaku_files/files.dart';

void main() => testAppSpec(filesApp, kinds: {PlatformKind.linux, PlatformKind.web});

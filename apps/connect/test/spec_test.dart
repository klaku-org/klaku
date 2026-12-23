import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_app/testing.dart';
import 'package:klaku_connect_app/connect.dart';

void main() => testAppSpec(connectApp, kinds: {PlatformKind.linux, PlatformKind.android});

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';

/// An app whose environment says whether it has a camera, through the
/// platform.
final scanner = KlakuAppSpec<bool>(
  id: 'scanner',
  appId: 'org.klaku.Scanner',
  title: 'Scanner',
  uses: const {Capability.camera},
  environment: (platform) async => platform.uses(Capability.camera),
  entries: {
    'main': (start) => AppRoot.home(Text(start.environment ? 'camera' : 'no camera', textDirection: TextDirection.ltr)),
  },
);

void main() {
  test('a capability is there on the platforms that have it', () {
    expect(
      KlakuPlatform.memory('a', kind: PlatformKind.android, uses: {Capability.camera}).uses(Capability.camera),
      isTrue,
    );
    expect(
      KlakuPlatform.memory('a', kind: PlatformKind.linux, uses: {Capability.camera}).uses(Capability.camera),
      isFalse,
    );
  });

  test('a capability the app did not declare is refused', () {
    final platform = KlakuPlatform.memory('a', kind: PlatformKind.android, uses: {});
    expect(() => platform.uses(Capability.camera), throwsStateError);
    expect(KlakuPlatform.memory('a').uses(Capability.camera), isFalse, reason: 'unchecked without a declaration');
  });

  test('an app hosted by another declares its own', () {
    final host = KlakuPlatform.memory('desktop', uses: {Capability.windows});
    expect(() => host.forApp('files', uses: {}).uses(Capability.windows), throwsStateError);
  });

  testWidgets('an app is built from its spec, at an entry it has', (tester) async {
    final platform = KlakuPlatform.memory('scanner', kind: PlatformKind.android, uses: scanner.uses);
    await tester.pumpWidget(scanner.app(platform, await scanner.environment(platform)));
    expect(find.text('camera'), findsOneWidget);
    expect(() => scanner.app(platform, true, entry: 'homeMain'), throwsArgumentError);
  });
}

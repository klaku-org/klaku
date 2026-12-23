/// Test helpers for every app's spec.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'klaku_app.dart';

/// Defines the tests every app's spec passes, run from the app's folder:
///
/// - On each of [kinds], its environment is made on a memory platform for
///   that kind, which refuses a capability the spec does not declare, and
///   each of its entries builds a root. A kind whose environment needs the
///   real platform (Files on Android, which asks Android for its storage)
///   is left out of [kinds].
/// - Where it has an Android runner, its own manifest asks for exactly the
///   permissions its capabilities need, nothing missing and nothing over.
void testAppSpec<E>(KlakuAppSpec<E> spec, {required Set<PlatformKind> kinds}) {
  for (final kind in kinds) {
    test('${spec.id} on ${kind.name} uses only what it declares, and each entry starts', () async {
      final platform = KlakuPlatform.memory(spec.id, kind: kind, uses: spec.uses);
      final environment = await spec.environment(platform);
      for (final entry in spec.entries.values) {
        expect(entry(AppStart(platform: platform, environment: environment)), isA<AppRoot>());
      }
    });
  }

  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (manifest.existsSync()) {
    test('${spec.id}\'s Android manifest asks for what its capabilities need', () {
      final asked = {
        for (final match in RegExp(
          r'<uses-permission\s+android:name="([^"]+)"',
        ).allMatches(manifest.readAsStringSync()))
          match[1]!,
      };
      expect(asked, {for (final capability in spec.uses) ...capability.androidPermissions});
    });
  }
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Every Klaku app is open to agents (KlakuApp sees to that, by its id),
  // and is worth opening: each has a test that its screens are ready for
  // one, which is that a screen reader can use them too, and that each of
  // its commands does what it says. A new app fails here until it has both.
  test('every app tests that agents can use it', () {
    final apps = Directory('../../apps')
        .listSync()
        .whereType<Directory>()
        .where((d) => File('${d.path}/pubspec.yaml').existsSync());
    expect(apps, isNotEmpty);
    final missing = [
      for (final app in apps)
        for (final helper in ['expectAgentReady', 'expectCommands'])
          if (File('${app.path}/test/agent_test.dart') case final test
              when !test.existsSync() || !test.readAsStringSync().contains('$helper('))
            '${app.path.split('/').last}: test/agent_test.dart calling $helper',
    ];
    expect(missing, isEmpty);
  });
}

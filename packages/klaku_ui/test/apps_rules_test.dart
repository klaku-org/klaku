import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/testing.dart';

/// Applies the look rule that each app's `testAppRules` enforces to
/// klaku_window as well, since it draws inside every app.
void main() {
  test('klaku_window chooses meaning, never looks', () {
    expect(lookOffenders(Directory('../klaku_window/lib')), isEmpty);
  });

  test('words written into UI code are found, and values put in them are not words', () {
    final dir = Directory.systemTemp.createTempSync('words');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/view.dart').writeAsStringSync('''
Text('Hello')
KButton(label: 'Try again')
Text('\${place.count}')
KIconButton(tooltip: strings.close)
// klaku: a name, the same in every language.
Text('Klaku')
semanticIdentifier: 'key.space',
''');
    expect(wordOffenders(dir).map((o) => o.split(' ').first), ['${dir.path}/view.dart:1', '${dir.path}/view.dart:2']);
  });
}

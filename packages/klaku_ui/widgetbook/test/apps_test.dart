import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Checks that every view an app exports to the Widgetbook in its `views.dart`
/// has a story in its folder under Apps, so a screen added without a story
/// fails here.
void main() {
  final apps = Directory('../../../apps')
      .listSync()
      .whereType<Directory>()
      .where((app) => File('${app.path}/lib/views.dart').existsSync());

  test('there are apps to look in', () => expect(apps, isNotEmpty));

  for (final app in apps) {
    final name = app.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    test('$name: each of its views has a story', () {
      final stories = File('lib/apps/$name.dart');
      expect(stories.existsSync(), isTrue, reason: 'lib/apps/$name.dart holds its folder');
      final shown = stories.readAsStringSync();
      final missing = [
        for (final view in _views(app))
          if (!RegExp("WidgetbookComponent\\(\\s*name: '${RegExp.escape(view)}'").hasMatch(shown)) view,
      ];
      expect(
        missing,
        isEmpty,
        reason: 'each needs a WidgetbookComponent in lib/apps/$name.dart, and its paths in widgetbook_test.dart',
      );
    });
  }
}

/// The public `…View` widgets declared in the files [app]'s `views.dart`
/// exports.
List<String> _views(Directory app) => [
  for (final line in File('${app.path}/lib/views.dart').readAsLinesSync())
    if (RegExp(r"^export '([^']+)'").firstMatch(line) case final export?)
      for (final match in RegExp(
        r'^class ([A-Z]\w*View) extends',
        multiLine: true,
      ).allMatches(File('${app.path}/lib/${export[1]}').readAsStringSync()))
        match[1]!,
];

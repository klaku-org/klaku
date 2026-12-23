@Tags(['new_app'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `tool/new_app.dart`, the generator the new-app skill runs.
void main() {
  final tool = File('../../tool/new_app.dart').absolute.path;

  test('it writes an app, and puts it in the workspace, cog.toml and the Widgetbook', () async {
    final root = Directory.systemTemp.createTempSync('new_app');
    addTearDown(() => root.deleteSync(recursive: true));
    void write(String path, String text) =>
        (File('${root.path}/$path')..createSync(recursive: true)).writeAsStringSync(text);
    Directory('${root.path}/apps/calculator').createSync(recursive: true);
    Directory('${root.path}/apps/files').createSync(recursive: true);
    write('pubspec.yaml', 'workspace:\n  - apps/calculator\n  - apps/files\n  - packages/klaku_app\n');
    write(
      'cog.toml',
      'scopes = [\n  "calculator",\n  "files",\n  "klaku_app",\n]\n\n[monorepo.packages.calculator]\npath = "apps/calculator"\n',
    );
    write('packages/klaku_ui/widgetbook/pubspec.yaml', 'dependencies:\n  klaku_calculator: any\n  klaku_ui: any\n');
    write(
      'packages/klaku_ui/widgetbook/lib/main.dart',
      "import 'apps/calculator.dart';\nimport 'apps/frame.dart';\n\nfinal apps = WidgetbookCategory(name: 'Apps', children: [calculator]);\n",
    );
    write(
      'packages/klaku_ui/widgetbook/test/widgetbook_test.dart',
      "const paths = [\n    'apps/calculator/calculatorview/as-it-opens',\n];\n",
    );

    final run = await Process.run('dart', [tool, 'notes', 'Klaku Notes', '--root', root.path, '--no-runners']);
    expect(run.exitCode, 0, reason: '${run.stdout}${run.stderr}');

    String read(String path) => File('${root.path}/$path').readAsStringSync();
    for (final path in [
      'apps/notes/lib/notes.dart',
      'apps/notes/lib/main.dart',
      'apps/notes/lib/l10n/notes_de.arb',
      'apps/notes/lib/src/ui/home/home_page.dart',
      'apps/notes/test/agent_test.dart',
      'apps/notes/CLAUDE.md',
      'packages/klaku_ui/widgetbook/lib/apps/notes.dart',
    ]) {
      expect(File('${root.path}/$path').existsSync(), isTrue, reason: path);
    }
    expect(read('apps/notes/lib/notes.dart'), contains("appId: 'org.klaku.Notes'"));
    expect(read('pubspec.yaml'), contains('  - apps/files\n  - apps/notes\n  - packages/klaku_app\n'));
    expect(read('cog.toml'), contains('  "files",\n  "notes",\n  "klaku_app",'));
    expect(read('cog.toml'), contains('[monorepo.packages.notes]\npath = "apps/notes"'));
    expect(
      read('packages/klaku_ui/widgetbook/lib/main.dart'),
      contains("import 'apps/frame.dart';\nimport 'apps/notes.dart';"),
    );
    expect(read('packages/klaku_ui/widgetbook/lib/main.dart'), contains('children: [notesApp, calculator]'));
    expect(
      read('packages/klaku_ui/widgetbook/test/widgetbook_test.dart'),
      contains("'apps/notes/homeview/as-it-opens'"),
    );
  });

  test('it refuses an app that is there already, and a name that is not one', () async {
    final root = Directory.systemTemp.createTempSync('new_app');
    addTearDown(() => root.deleteSync(recursive: true));
    Directory('${root.path}/apps/notes').createSync(recursive: true);
    expect((await Process.run('dart', [tool, 'notes', 'Klaku Notes', '--root', root.path])).exitCode, 1);
    expect((await Process.run('dart', [tool, 'Notes!', 'Klaku Notes', '--root', root.path])).exitCode, 64);
  });

  // Slow: run with `flutter test --tags slow`. It makes an app in a git
  // worktree of what is committed, with its runners, and runs its analysis
  // and tests, its goldens written first.
  test(
    'an app it makes passes analysis and its tests with no hand edits',
    () async {
      final worktree = '${Directory.systemTemp.createTempSync('new_app').path}/klaku';
      final repo = File('../..').absolute.path;
      expect(
        (await Process.run('git', ['worktree', 'add', '--detach', worktree, 'HEAD'], workingDirectory: repo)).exitCode,
        0,
      );
      addTearDown(() => Process.runSync('git', ['worktree', 'remove', '--force', worktree], workingDirectory: repo));
      Future<void> run(String command, List<String> args, String where) async {
        final result = await Process.run(command, args, workingDirectory: '$worktree/$where');
        expect(result.exitCode, 0, reason: '$command ${args.join(' ')}:\n${result.stdout}${result.stderr}');
      }

      await run('dart', ['tool/new_app.dart', 'notes', 'Klaku Notes', '--android'], '.');
      await run('flutter', ['analyze'], '.');
      await run('flutter', ['test', '--update-goldens'], 'apps/notes');
      await run('flutter', ['test'], 'apps/notes');
      await run('flutter', ['test'], 'packages/klaku_ui/widgetbook');
    },
    tags: ['slow'],
    timeout: const Timeout(Duration(minutes: 15)),
  );
}

// Makes a new Klaku app: `dart tool/new_app.dart <id> "<Title>"
// [--android] [--web] [--root <folder>] [--no-runners]`, run from the
// repository's root. It writes apps/<id> (its spec, environment, a first
// screen split as the new-screen skill splits one, with a setting and a
// command, its words in English and German, and its tests), a story in the
// Widgetbook, and the app in the workspace and cog.toml; then the runners,
// with `flutter create`, unless --no-runners. The new-app skill runs it and
// says what is left.
//
// Plain Dart with dart:io alone, so it runs without resolving the workspace.
import 'dart:io';

Future<void> main(List<String> arguments) async {
  final args = <String>[];
  var android = false, web = false, runners = true;
  var root = '.';
  for (var i = 0; i < arguments.length; i++) {
    switch (arguments[i]) {
      case '--android':
        android = true;
      case '--web':
        web = true;
      case '--no-runners':
        runners = false;
      case '--root' when i + 1 < arguments.length:
        root = arguments[++i];
      case final arg:
        args.add(arg);
    }
  }
  if (args.length != 2 || !RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(args[0])) {
    stderr.writeln('usage: dart tool/new_app.dart <id> "<Title>" [--android] [--web] [--root <folder>] [--no-runners]');
    stderr.writeln('  <id> is lowercase, as `notes`; <Title> is the app\'s name, as "Klaku Notes".');
    exitCode = 64;
    return;
  }
  final app = App(args[0], args[1]);
  final folder = Directory('$root/apps/${app.id}');
  if (folder.existsSync()) {
    stderr.writeln('apps/${app.id} is there already');
    exitCode = 1;
    return;
  }
  for (final MapEntry(key: path, value: text) in app.files().entries) {
    final file = File('${folder.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
  }
  final story = File('$root/packages/klaku_ui/widgetbook/lib/apps/${app.id}.dart');
  story
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(app.story());
  addToWorkspace(root, app);
  addToCog(root, app);
  addToWidgetbook(root, app);
  // As the repository writes Dart, what gen-l10n makes aside.
  await Process.run('dart', [
    'format',
    for (final path in app.files().keys)
      if (path.endsWith('.dart')) '${folder.path}/$path',
    story.path,
    '$root/packages/klaku_ui/widgetbook/lib/main.dart',
  ]);
  if (!runners) return;
  final platforms = ['linux', if (android) 'android', if (web) 'web'];
  final created = await Process.run('flutter', [
    'create',
    '--org',
    'org.klaku',
    '--project-name',
    app.package,
    '--platforms',
    platforms.join(','),
    '.',
  ], workingDirectory: folder.path);
  stdout.write(created.stdout);
  stderr.write(created.stderr);
  // What `flutter create` writes that Klaku's apps have no use for.
  for (final extra in ['README.md', 'analysis_options.yaml', 'test/widget_test.dart']) {
    final file = File('${folder.path}/$extra');
    if (file.existsSync()) file.deleteSync();
  }
  // gen-l10n makes no folder for its list of what is untranslated.
  Directory('${folder.path}/build').createSync(recursive: true);
  final gen = await Process.run('flutter', ['gen-l10n'], workingDirectory: folder.path);
  stderr.write(gen.stderr);
}

/// Adds the app to the root pubspec's workspace, among the apps by name.
void addToWorkspace(String root, App app) {
  final file = File('$root/pubspec.yaml');
  final lines = file.readAsLinesSync();
  final apps = [
    for (final (i, line) in lines.indexed)
      if (line.startsWith('  - apps/')) i,
  ];
  final at = apps.firstWhere((i) => lines[i].compareTo('  - apps/${app.id}') > 0, orElse: () => apps.last + 1);
  lines.insert(at, '  - apps/${app.id}');
  file.writeAsStringSync('${lines.join('\n')}\n');
}

/// Adds the app's scope and package to cog.toml.
void addToCog(String root, App app) {
  final file = File('$root/cog.toml');
  var text = file.readAsStringSync();
  // Among the apps' scopes, which come first, by name.
  final scopes = RegExp(r'^  "([a-z_]+)",$', multiLine: true).allMatches(text).toList();
  final apps = scopes.takeWhile((m) => Directory('$root/apps/${m[1]}').existsSync() || m[1] == app.id).toList();
  final after = apps.where((m) => m[1]!.compareTo(app.id) > 0).firstOrNull;
  final at = after?.start ?? (apps.isEmpty ? text.indexOf('scopes = [\n') + 'scopes = [\n'.length : apps.last.end + 1);
  text = '${text.substring(0, at)}  "${app.id}",\n${text.substring(at)}';
  text = text.replaceFirst(
    '[monorepo.packages.',
    '[monorepo.packages.${app.id}]\npath = "apps/${app.id}"\n\n[monorepo.packages.',
  );
  file.writeAsStringSync(text);
}

/// Adds the app to the Widgetbook: its dependency, its folder of stories, and
/// their paths in the Widgetbook's test.
void addToWidgetbook(String root, App app) {
  final widgetbook = '$root/packages/klaku_ui/widgetbook';
  final pubspec = File('$widgetbook/pubspec.yaml');
  pubspec.writeAsStringSync(
    pubspec.readAsStringSync().replaceFirst('  klaku_ui: any\n', '  ${app.package}: any\n  klaku_ui: any\n'),
  );
  final main = File('$widgetbook/lib/main.dart');
  final lines = main.readAsLinesSync();
  final import = "import 'apps/${app.id}.dart';";
  final apps = [
    for (final (i, line) in lines.indexed)
      if (line.startsWith("import 'apps/")) i,
  ];
  lines.insert(apps.firstWhere((i) => lines[i].compareTo(import) > 0, orElse: () => apps.last + 1), import);
  main.writeAsStringSync(
    '${lines.join('\n')}\n'.replaceFirst(
      RegExp(r"WidgetbookCategory\(name: 'Apps', children: \["),
      "WidgetbookCategory(name: 'Apps', children: [${app.id}App, ",
    ),
  );
  final test = File('$widgetbook/test/widgetbook_test.dart');
  test.writeAsStringSync(
    test.readAsStringSync().replaceFirst(
      "    'apps/calculator/",
      "    'apps/${app.id}/homeview/as-it-opens',\n    'apps/${app.id}/homeview/after-a-few-adds',\n    'apps/calculator/",
    ),
  );
}

/// The app to make, and what it is made of.
class App {
  App(this.id, this.title)
    : cls = id.split('_').map((part) => part[0].toUpperCase() + part.substring(1)).join(),
      package = 'klaku_$id';

  /// The app's Klaku name, as `notes`.
  final String id;

  /// Its name, as `Klaku Notes`.
  final String title;

  /// Its name in Dart's classes, as `Notes`.
  final String cls;

  /// Its Dart package, as `klaku_notes`.
  final String package;

  Map<String, String> files() => {
    'pubspec.yaml': _pubspec,
    'l10n.yaml': _l10n,
    'CLAUDE.md': _claude,
    'todo.md': '# Todo\n\n## First version\n\n- **What $title is for**, in its first screen.\n',
    'lib/main.dart': _main,
    'lib/$id.dart': _spec,
    'lib/views.dart': _views,
    'lib/l10n/${id}_en.arb': _arbEn,
    'lib/l10n/${id}_de.arb': _arbDe,
    'lib/src/data/services/environment.dart': _environment,
    'lib/src/data/services/native_environment.dart': _nativeEnvironment,
    'lib/src/data/repositories/${id}_prefs.dart': _prefs,
    'lib/src/ui/strings.dart': _strings,
    'lib/src/ui/home/home_state.dart': _state,
    'lib/src/ui/home/home_view.dart': _view,
    'lib/src/ui/home/home_view_model.dart': _viewModel,
    'lib/src/ui/home/home_page.dart': _page,
    'test/flutter_test_config.dart': _testConfig,
    'test/layering_test.dart': "import 'package:klaku_ui/testing.dart';\n\nvoid main() => testAppRules(platformFree: ['lib/src/domain', 'lib/src/data/repositories', 'lib/src/ui']);\n",
    'test/strings_test.dart': "import 'package:klaku_ui/testing.dart';\n\nvoid main() => testStrings();\n",
    'test/spec_test.dart': _specTest,
    'test/screens_test.dart': _screensTest,
    'test/agent_test.dart': _agentTest,
  };

  String get _pubspec =>
      '''
name: $package
description: "$title."
publish_to: 'none'

version: 0.1.0+1

environment:
  sdk: ^3.13.3

# One of the apps in the Klaku workspace; see the root pubspec.
resolution: workspace

dependencies:
  flutter:
    sdk: flutter
  # The words' plurals and choices, which the code gen-l10n makes from
  # lib/l10n uses.
  flutter_localizations:
    sdk: flutter
  intl: any

  klaku_app: any
  klaku_ui: any
  klaku_window: any

dev_dependencies:
  klaku_agent: any
  flutter_test:
    sdk: flutter

  flutter_lints: ^6.0.0

flutter:
  # The words, from l10n.yaml.
  generate: true
''';

  String get _l10n =>
      '''
# $title's words, in English and German: lib/l10n's ARB files, generated
# into lib/src/l10n/generated by `flutter gen-l10n`, run from this app after
# changing them; test/strings_test.dart checks they are current and
# translated.
arb-dir: lib/l10n
template-arb-file: ${id}_en.arb
output-dir: lib/src/l10n/generated
output-localization-file: ${id}_strings.dart
output-class: ${cls}Strings
nullable-getter: true
format: true
untranslated-messages-file: build/untranslated.json
preferred-supported-locales: [en]
''';

  String get _claude =>
      '''
# $title

**$title**. Described once in `lib/$id.dart` (`${id}App`, a
`KlakuAppSpec`), which `lib/main.dart` runs; its environment
(`lib/src/data/services/environment.dart`) is made from the platform in
`native_environment.dart`, and holds its settings (`${cls}Prefs`). Its first
screen is `lib/src/ui/home`: `HomeView`, drawn from `HomeState` in the
Widgetbook, `HomePage` over `HomeViewModel`, whose commands agents can do.
Its words are `lib/l10n`'s ARB files, English and German, generated by
`flutter gen-l10n` (`l10n.yaml`) and read through `stringsOf`. Open work in
`apps/$id/todo.md`.
''';

  String get _main =>
      '''
import 'package:klaku_app/klaku_app.dart';

import '$id.dart';

void main() => runKlakuApp(${id}App);
''';

  String get _spec =>
      '''
/// $title, described once.
library;

import 'package:klaku_app/klaku_app.dart';

import 'src/data/services/environment.dart';
import 'src/data/services/native_environment.dart';
import 'src/l10n/generated/${id}_strings.dart';
import 'src/ui/home/home_page.dart';
import 'src/ui/home/home_view_model.dart';

/// $title.
final ${id}App = KlakuAppSpec<${cls}Environment>(
  id: '$id',
  appId: 'org.klaku.$cls',
  title: '$title',
  environment: ${_lower(cls)}Environment,
  commands: (environment) => environment.settings.commands(),
  strings: ${cls}Strings.delegate,
  entries: {'main': (start) => AppRoot.home(HomePage(viewModel: HomeViewModel(start.environment), window: start.window))},
);
''';

  String get _views =>
      '''
/// $title's views, which draw from plain values, plus the types needed to
/// build those values. Used by the Widgetbook.
library;

export 'src/ui/home/home_state.dart';
export 'src/ui/home/home_view.dart';
''';

  String get _arbEn =>
      '''
{
  "@@locale": "en",
  "home": "${id.replaceAll('_', ' ')}",
  "@home": {
    "description": "The first screen's title. Lowercase in English."
  },
  "greeting": "Greet me",
  "@greeting": {
    "description": "The setting that shows the greeting."
  },
  "hello": "Hello from $title.",
  "@hello": {
    "description": "The greeting."
  },
  "count": "{count, plural, =0{Nothing added yet} =1{Added once} other{Added {count} times}}",
  "@count": {
    "description": "How many times Add was pressed.",
    "placeholders": {
      "count": {
        "type": "int"
      }
    }
  },
  "add": "Add",
  "@add": {
    "description": "Button, and command, that adds one."
  }
}
''';

  String get _arbDe =>
      '''
{
  "@@locale": "de",
  "home": "${id.replaceAll('_', ' ')}",
  "greeting": "Begrüße mich",
  "hello": "Hallo von $title.",
  "count": "{count, plural, =0{Noch nichts hinzugefügt} =1{Einmal hinzugefügt} other{{count}-mal hinzugefügt}}",
  "add": "Hinzufügen"
}
''';

  String get _environment =>
      '''
import 'package:klaku_app/klaku_app.dart';

import '../repositories/${id}_prefs.dart';

/// Everything $title depends on that differs by platform. Made from the
/// platform in one place, `${_lower(cls)}Environment` in `native_environment.dart`.
/// Adding a service here means every platform must provide it.
class ${cls}Environment {
  ${cls}Environment(this.platform)
    : settings = Prefs(JsonFile(platform.folders.config.childFile('settings.json')), ${cls}Prefs.all)..load();

  final KlakuPlatform platform;

  /// The app's settings, keyed by [${cls}Prefs].
  final Prefs settings;
}
''';

  String get _nativeEnvironment =>
      '''
import 'package:klaku_app/klaku_app.dart' show KlakuPlatform;

import 'environment.dart';

/// $title's environment on [platform].
Future<${cls}Environment> ${_lower(cls)}Environment(KlakuPlatform platform) async => ${cls}Environment(platform);
''';

  String get _prefs =>
      '''
import 'package:klaku_app/klaku_app.dart';

/// $title's settings, in `settings.json` in the platform's folder for it.
abstract final class ${cls}Prefs {
  static const greeting = BoolPref('greeting', true, description: 'Whether the first screen greets the person.');

  static const all = [greeting];
}
''';

  String get _strings =>
      '''
import 'package:flutter/widgets.dart';

import '../l10n/generated/${id}_strings.dart';

export '../l10n/generated/${id}_strings.dart' show ${cls}Strings;

/// The app's words in [context]'s language, English where the app gave none,
/// as a story in the Widgetbook does.
${cls}Strings stringsOf(BuildContext context) => ${cls}Strings.of(context) ?? lookup${cls}Strings(const Locale('en'));
''';

  String get _state => '''
import 'package:flutter/foundation.dart';

/// The first screen, as plain values.
@immutable
class HomeState {
  const HomeState({this.greeting = true, this.count = 0});

  /// Whether it greets the person.
  final bool greeting;

  /// How many times Add was pressed.
  final int count;
}
''';

  String get _view =>
      '''
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../strings.dart';
import 'home_state.dart';

/// $title's first screen, drawn from plain values.
class HomeView extends StatelessWidget {
  const HomeView({
    required this.state,
    this.onGreeting,
    this.onAdd,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  final HomeState state;

  /// Turns the greeting on or off.
  final ValueChanged<bool>? onGreeting;

  final VoidCallback? onAdd;

  /// What a frameless window needs from the screen instead of a frame.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  Widget build(BuildContext context) {
    final strings = stringsOf(context);
    final grid = KLayoutGrid.of(context);
    return ResizeFrame(
      enabled: onBeginResize != null,
      onResize: onBeginResize ?? (_) {},
      child: KPage(
        child: AppScreen(
          title: strings.home,
          onClose: onClose,
          onDragStart: onBeginMove,
          body: (context, heading) => ListView(
            children: [
              ?heading,
              if (state.greeting)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: grid.margin),
                  child: Text(strings.hello),
                ),
              KListRow(
                title: Text(strings.greeting),
                semanticIdentifier: 'greeting',
                semanticsToggled: state.greeting,
                onPressed: onGreeting == null ? null : () => onGreeting!(!state.greeting),
                trailing: ExcludeSemantics(child: KSwitch(value: state.greeting, onChanged: onGreeting)),
              ),
              Padding(
                padding: EdgeInsets.all(grid.margin),
                child: Row(
                  children: [
                    Expanded(child: Text(strings.count(state.count))),
                    KButton(label: strings.add, semanticIdentifier: 'add', onPressed: onAdd),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
''';

  String get _viewModel =>
      '''
import 'package:klaku_app/klaku_app.dart';

import '../../data/repositories/${id}_prefs.dart';
import '../../data/services/environment.dart';
import '../strings.dart';
import 'home_state.dart';

/// The first screen's logic: a count, and whether it greets the person.
class HomeViewModel extends KViewModel<Never> {
  HomeViewModel(this.environment) {
    environment.settings.watch(${cls}Prefs.greeting).addListener(notifyListeners);
  }

  final ${cls}Environment environment;
  var _count = 0;

  HomeState get state => HomeState(greeting: environment.settings.get(${cls}Prefs.greeting), count: _count);

  void setGreeting(bool on) => environment.settings.set(${cls}Prefs.greeting, on);

  void add() {
    _count++;
    notifyListeners();
  }

  @override
  List<AppCommand> get commands => [
    AppCommand(
      id: 'add',
      description: 'Adds one to the count, answering the count now.',
      label: (context) => stringsOf(context).add,
      effect: CommandEffect.change,
      result: const {'type': 'integer'},
      run: (_) {
        add();
        return _count;
      },
    ),
  ];

  @override
  void dispose() {
    environment.settings.watch(${cls}Prefs.greeting).removeListener(notifyListeners);
    super.dispose();
  }
}
''';

  String get _page => '''
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'home_view.dart';
import 'home_view_model.dart';

/// The running first screen: [HomeView] over the view model it is given,
/// which it starts and disposes.
class HomePage extends StatelessWidget {
  const HomePage({required this.viewModel, this.window = const FramedWindow(), super.key});

  final HomeViewModel viewModel;

  /// The window the page fills. If frameless, the page draws its own frame.
  final AppWindow window;

  @override
  Widget build(BuildContext context) {
    final frameless = window.frameless;
    return ViewModelScope(
      create: () => viewModel,
      builder: (context, vm) => HomeView(
        state: vm.state,
        onGreeting: vm.setGreeting,
        onAdd: vm.add,
        onClose: frameless ? window.close : null,
        onBeginMove: frameless ? window.beginMove : null,
        onBeginResize: frameless ? window.beginResize : null,
      ),
    );
  }
}
''';

  String get _testConfig => '''
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/testing.dart';

/// Loads Klaku's fonts, so goldens show Hanken Grotesk and real icons instead
/// of the test font's boxes.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadKlakuFonts();
  await testMain();
}
''';

  String get _specTest =>
      '''
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_app/testing.dart';
import 'package:$package/$id.dart';

void main() => testAppSpec(${id}App, kinds: PlatformKind.values.toSet());
''';

  String get _screensTest =>
      '''
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:$package/src/data/services/environment.dart';
import 'package:$package/src/ui/home/home_page.dart';
import 'package:$package/src/ui/home/home_view_model.dart';
import 'package:klaku_ui/testing.dart';

/// Goldens of every screen, light and dark, in `test/screens/`.
void main() {
  testScreens('the first screen', (tester, scheme) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final environment = ${cls}Environment(KlakuPlatform.memory('$id'));
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: HomePage(viewModel: HomeViewModel(environment)),
      ),
    );
    await expectScreen(tester, 'home', scheme);
  });
}
''';

  String get _agentTest =>
      '''
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:$package/src/data/services/environment.dart';
import 'package:$package/src/ui/home/home_page.dart';
import 'package:$package/src/ui/home/home_view_model.dart';

/// $title as an agent sees it: ready to be read and used through its
/// semantics alone, and each of its commands doing what it says.
void main() {
  testWidgets('the first screen is ready for an agent', (tester) async {
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: HomePage(viewModel: HomeViewModel(${cls}Environment(KlakuPlatform.memory('$id')))),
      ),
    );
    await expectAgentReady(tester);
  });

  test('each of its commands does what it says', () async {
    final environment = ${cls}Environment(KlakuPlatform.memory('$id'));
    final vm = HomeViewModel(environment);
    addTearDown(vm.dispose);
    await expectCommands([...vm.commands, ...environment.settings.commands()], {
      'add': {},
      'setting_greeting': {},
      'set_greeting': {'value': false},
    });
    expect(vm.state.count, 1);
    expect(vm.state.greeting, isFalse);
  });
}
''';

  /// The Widgetbook's folder of stories for the app.
  String story() =>
      '''
import 'package:flutter/widgets.dart';
import 'package:$package/views.dart';
import 'package:widgetbook/widgetbook.dart';

import 'frame.dart';

/// $title's first screen: as it opens, and after a few adds.
final ${id}App = WidgetbookFolder(
  name: '$cls',
  children: [
    WidgetbookComponent(
      name: 'HomeView',
      useCases: [
        WidgetbookUseCase(name: 'as it opens', builder: (context) => _home(const HomeState())),
        WidgetbookUseCase(name: 'after a few adds', builder: (context) => _home(const HomeState(count: 3))),
      ],
    ),
  ],
);

Widget _home(HomeState state) => framed(phone, HomeView(state: state, onGreeting: ignore, onAdd: () {}));
''';
}

String _lower(String cls) => cls[0].toLowerCase() + cls.substring(1);

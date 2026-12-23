import 'package:file/memory.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/klaku_agent.dart' show CommandRegistry;
import 'package:klaku_app/klaku_app.dart';

enum Look { list, tiles }

const tidy = BoolPref('tidy', true, description: 'Whether things are tidied.');
const look = ChoicePref('look', Look.values, Look.list, description: 'How a folder is shown.');
const kept = StringsPref('kept', description: 'Folders kept at hand.');

class Tape extends KViewModel<Never> {
  var cleared = 0;
  var entries = 3;

  @override
  List<AppCommand> get commands => [
    AppCommand(
      id: 'clear',
      description: 'Clears the tape.',
      label: (_) => 'Clear',
      effect: CommandEffect.destroy,
      keys: const [SingleActivator(LogicalKeyboardKey.escape)],
      run: (_) {
        cleared++;
        entries = 0;
        return null;
      },
    ),
    AppCommand(
      id: 'count',
      description: 'How many entries the tape has.',
      label: (_) => 'Count',
      effect: CommandEffect.read,
      result: const {'type': 'integer'},
      run: (_) => entries,
    ),
  ];
}

void main() {
  test('each settings key reads, and those an agent can send also set', () async {
    final prefs = Prefs(JsonFile(MemoryFileSystem().file('/p.json')), [tidy, look, kept]);
    final commands = {for (final command in prefs.commands()) command.id: command};
    expect(commands.keys, ['setting_tidy', 'set_tidy', 'setting_look', 'set_look', 'setting_kept']);
    expect(await commands['setting_look']!({}), 'list');
    await commands['set_look']!({'value': 'tiles'});
    expect(prefs.get(look), Look.tiles);
    await expectLater(commands['set_look']!({'value': 'grid'}), throwsA(isA<CommandError>()));
    await commands['set_tidy']!({'value': false});
    expect(prefs.get(tidy), isFalse);
  });

  testWidgets('a screen\'s commands are there while it is, by name and by key', (tester) async {
    final tape = Tape();
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: ViewModelScope(create: () => tape, builder: (context, vm) => Text('${vm.entries}')),
      ),
    );
    final ids = [for (final command in CommandRegistry.instance.commands) command.id];
    expect(ids, containsAllInOrder(['clear', 'count', 'setting_transparency']));

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(tape.cleared, 1, reason: 'the person\'s own key asks nothing');

    await tester.pumpWidget(const SizedBox());
    expect(CommandRegistry.instance.commands, isEmpty);
  });

  testWidgets('an agent\'s call to one that destroys waits for the person to agree', (tester) async {
    final tape = Tape();
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: ViewModelScope(create: () => tape, builder: (context, vm) => Text('${vm.entries}')),
      ),
    );
    final done = CommandRegistry.instance.run('clear', {});
    await tester.pumpAndSettle();
    expect(find.text('Clear?'), findsOneWidget);
    expect(tape.cleared, 0);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    await done;
    expect(tape.cleared, 1);

    final refused = expectLater(CommandRegistry.instance.run('clear', {}), throwsA(isA<CommandError>()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await refused;
    expect(tape.cleared, 1);
    await tester.pumpWidget(const SizedBox());
  });
}

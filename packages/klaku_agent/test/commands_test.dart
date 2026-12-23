import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_agent/testing.dart';

const sum = StringArg('sum', 'The sum, such as 1+2.');
const places = IntArg('places', 'Decimal places.', optional: true);
const file = EntityArg('file', 'file', 'The file.');

String _label(BuildContext context) => 'evaluate';

AppCommand evaluate({List<String>? log}) => AppCommand(
  id: 'evaluate',
  description: 'Works out a sum.',
  label: _label,
  effect: CommandEffect.read,
  arguments: const [sum, places],
  result: const {
    'type': 'object',
    'properties': {
      'result': {'type': 'string'},
    },
    'required': ['result'],
  },
  run: (args) {
    log?.add('${args(sum)} ${args.has(places) ? args.optional(places) : 'unset'}');
    return {'result': '3'};
  },
);

void main() {
  test('a command reads its arguments by type, and tells a left-out one from a null', () async {
    final log = <String>[];
    final command = evaluate(log: log);
    await command({'sum': '1+2'});
    await command({'sum': '1+2', 'places': null});
    await command({'sum': '1+2', 'places': 2});
    expect(log, ['1+2 unset', '1+2 null', '1+2 2']);
  });

  test('a command called wrong says what to put right', () async {
    final command = evaluate();
    expect(() => command({}), throwsA(isA<CommandError>().having((e) => e.message, 'message', 'evaluate needs "sum"')));
    expect(() => command({'sum': 3}), throwsA(isA<CommandError>()));
    expect(() => command({'sum': '1', 'colour': 'red'}), throwsA(isA<CommandError>()));
  });

  test('its schema lists its arguments, the left-out ones not required', () {
    expect(evaluate().inputSchema['required'], ['sum']);
    expect((evaluate().inputSchema['properties']! as Map).keys, ['sum', 'places']);
  });

  test('an entity is taken by its id, or by its tag from the tree', () {
    expect(const CommandArgs({'file': 'file:Notes.txt'})(file), 'Notes.txt');
    expect(const CommandArgs({'file': 'Notes.txt'})(file), 'Notes.txt');
  });

  test('the registry has the innermost command of each name, and asks before what destroys', () async {
    final registry = CommandRegistry.instance;
    final app = Object();
    final screen = Object();
    var asked = 0;
    var cleared = 0;
    final clear = AppCommand(
      id: 'clear',
      description: 'Clears the tape.',
      label: _label,
      effect: CommandEffect.destroy,
      run: (_) => cleared++,
    );
    registry.add(app, [evaluate(), clear], confirm: (_) async => ++asked > 1);
    registry.add(screen, [evaluate()], confirm: (_) async => true);
    expect([for (final c in registry.commands) c.id], ['evaluate', 'clear']);

    await expectLater(registry.run('clear', {}), throwsA(isA<CommandError>()));
    await registry.run('clear', {});
    expect((asked, cleared), (2, 1));

    registry
      ..remove(screen)
      ..remove(app);
    expect(registry.commands, isEmpty);
    await expectLater(registry.run('clear', {}), throwsA(isA<CommandError>()));
  });

  test('expectCommands calls each once and checks its answer', () async {
    await expectCommands(
      [evaluate()],
      {
        'evaluate': {'sum': '1+2'},
      },
    );
    final wrong = AppCommand(
      id: 'wrong',
      description: 'Answers a number where it says text.',
      label: _label,
      effect: CommandEffect.read,
      result: const {'type': 'string'},
      run: (_) => 3,
    );
    await expectLater(expectCommands([wrong], {'wrong': {}}), throwsA(isA<TestFailure>()));
    await expectLater(expectCommands([wrong], {}), throwsA(isA<TestFailure>()));
  });
}

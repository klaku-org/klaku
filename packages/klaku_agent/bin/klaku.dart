import 'dart:convert';
import 'dart:io';

import 'package:klaku_agent/src/agent_client.dart';
import 'package:klaku_agent/src/mcp_server.dart';

const _usage = '''
Reads, sees and acts on the Klaku apps open to agents (run with
KLAKU_AGENT=1; on a phone on USB, after adb shell setprop debug.klaku.agent 1
and the app started again).

  klaku agent apps                           the apps open to agents
  klaku agent tree <app>                     what is in its windows
  klaku agent shot <app> [folder]            each window as drawn, a PNG
  klaku agent act <app> <node> <action> [text]
                                             does an action, then shows the tree
  klaku agent commands <app>                 what it can do, by name
  klaku agent do <app> <command> [json]      does one, with its arguments as a
                                             JSON object, and prints its answer
  klaku agent mcp                            all that, as an MCP server on stdio

<app> is its name, `calculator`, or name.pid where two are running, or
name@serial or name.pid@serial on a phone. <node> is a node's #identifier
(without the #), its id, or its label. <action> is one it lists: tap,
longPress, setText (with the text), increase, scrollUp… or a custom one,
such as "Move up".

A shot goes in [folder], or the temporary one. --every <ms> --for <ms>
makes it a series, for what moves; on act, a series from the moment the
action is done, its files listed after the tree. --json prints what the
app sends.
''';

Future<void> main(List<String> arguments) async {
  final options = <String, String>{};
  final args = <String>[];
  for (var i = 0; i < arguments.length; i++) {
    switch (arguments[i]) {
      case '--json':
        options['json'] = '';
      case '--every' || '--for' when i + 1 < arguments.length:
        options[arguments[i].substring(2)] = arguments[++i];
      case final arg:
        args.add(arg);
    }
  }
  final (every, during) = (int.tryParse(options['every'] ?? ''), int.tryParse(options['for'] ?? ''));
  if ((every == null) != (during == null)) {
    stderr.writeln('klaku agent: a series takes --every and --for, both in milliseconds');
    exitCode = 64;
    return;
  }
  void show(Map<String, Object?> answer) => stdout.write(
    options.containsKey('json')
        ? '${const JsonEncoder.withIndent('  ').convert(answer)}\n'
        : AgentClient.describe(answer),
  );
  try {
    switch (args) {
      case ['apps']:
        (await AgentClient.apps()).forEach(stdout.writeln);
      case ['tree', final app]:
        show(await AgentClient.ask(app, {'op': 'tree'}));
      case ['shot', final app, ...final rest] when rest.length <= 1:
        final folder = Directory(rest.isEmpty ? Directory.systemTemp.path : rest.single);
        for (final file in await AgentClient.screenshot(app, folder, every: every, during: during)) {
          stdout.writeln(file.path);
        }
      case ['act', final app, final node, final action, ...final rest] when rest.length <= 1:
        final answer = await AgentClient.ask(app, {
          'op': 'act',
          'node': node,
          'action': action,
          if (rest.isNotEmpty) 'argument': rest.single,
          'every': ?every,
          'for': ?during,
        });
        show(answer);
        if (!options.containsKey('json')) {
          for (final file in await AgentClient.save(answer, Directory.systemTemp)) {
            stdout.writeln(file.path);
          }
        }
      case ['commands', final app]:
        final answer = await AgentClient.ask(app, {'op': 'commands'});
        stdout.write(options.containsKey('json') ? '${jsonEncode(answer)}\n' : AgentClient.describeCommands(answer));
      case ['do', final app, final command, ...final rest] when rest.length <= 1:
        final arguments = rest.isEmpty ? const <String, Object?>{} : jsonDecode(rest.single);
        if (arguments is! Map<String, Object?>) throw AgentFailure('the arguments are a JSON object, by name');
        final answer = await AgentClient.ask(app, {'op': 'do', 'command': command, 'args': arguments});
        stdout.writeln(const JsonEncoder.withIndent('  ').convert(answer['result']));
      case ['mcp']:
        await serveMcp(stdin, stdout, watch: const Duration(seconds: 2));
      case ['help' || '-h' || '--help']:
        stdout.write(_usage);
      default:
        stderr.write(_usage);
        exitCode = 64;
    }
  } on FormatException catch (e) {
    stderr.writeln('klaku agent: the arguments are not JSON: ${e.message}');
    exitCode = 64;
  } on AgentFailure catch (e) {
    stderr.writeln('klaku agent: ${e.message}');
    exitCode = 1;
  }
}

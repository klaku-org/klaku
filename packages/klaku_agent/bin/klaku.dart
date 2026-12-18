import 'dart:convert';
import 'dart:io';

import 'package:klaku_agent/src/agent_client.dart';
import 'package:klaku_agent/src/mcp_server.dart';

const _usage = '''
Reads, sees and acts on the Klaku apps open to agents (run with
KLAKU_AGENT=1; on a phone on USB, after adb shell setprop debug.klaku.agent 1
and the app started again).

  klaku apps                                 the apps open to agents
  klaku tree <app>                           what is in its windows
  klaku shot <app> [folder]                  each window as drawn, a PNG
  klaku act <app> <node> <action> [text]     does an action, then shows the tree
  klaku mcp                                  all that, as an MCP server on stdio

<app> is its name, `calculator`, or name.pid where two are running, or
name@serial or name.pid@serial on a phone. <node> is a node's #identifier
(without the #), its id, or its label. <action> is one it lists: tap, longPress, setText
(with the text), increase, scrollUp… or a custom one, such as "Move up".
A shot goes in [folder], or the temporary one. --json prints what the app
sends.
''';

Future<void> main(List<String> arguments) async {
  final json = arguments.contains('--json');
  final args = [for (final a in arguments) if (a != '--json') a];
  void show(Map<String, Object?> answer) =>
      stdout.write(json ? '${const JsonEncoder.withIndent('  ').convert(answer)}\n' : AgentClient.describe(answer));
  try {
    switch (args) {
      case ['apps']:
        (await AgentClient.apps()).forEach(stdout.writeln);
      case ['tree', final app]:
        show(await AgentClient.ask(app, {'op': 'tree'}));
      case ['shot', final app, ...final rest] when rest.length <= 1:
        final folder = rest.isEmpty ? Directory.systemTemp.path : rest.single;
        for (final file in await AgentClient.screenshot(app, Directory(folder))) {
          stdout.writeln(file.path);
        }
      case ['act', final app, final node, final action, ...final rest] when rest.length <= 1:
        show(await AgentClient.ask(app, {'op': 'act', 'node': node, 'action': action, if (rest.isNotEmpty) 'argument': rest.single}));
      case ['mcp']:
        await serveMcp(stdin, stdout);
      default:
        stderr.write(_usage);
        exitCode = 64;
    }
  } on AgentFailure catch (e) {
    stderr.writeln('klaku: ${e.message}');
    exitCode = 1;
  }
}

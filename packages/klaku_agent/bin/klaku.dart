import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:klaku_agent/src/agent_client.dart';
import 'package:klaku_agent/src/mcp_server.dart';
import 'package:klaku_agent/src/screen_recording.dart';

const _usage = '''
Reads, sees and acts on the Klaku apps open to agents (run with
KLAKU_AGENT=1; on a phone on USB, after adb shell setprop debug.klaku.agent 1
and the app started again).

  klaku apps                                 the apps open to agents
  klaku tree <app>                           what is in its windows
  klaku shot <app> [folder]                  each window as drawn, a PNG
  klaku act <app> <node> <action> [text]     does an action, then shows the tree
  klaku record <file.webm> --for <ms>        the desktop, a clip to watch (GNOME)
  klaku mcp                                  all that, as an MCP server on stdio

<app> is its name, `calculator`, or name.pid where two are running, or
name@serial or name.pid@serial on a phone. <node> is a node's #identifier
(without the #), its id, or its label. <action> is one it lists: tap,
longPress, setText (with the text), increase, scrollUp… or a custom one,
such as "Move up".

A shot goes in [folder], or the temporary one. --every <ms> --for <ms>
makes it a series, for what moves; on act, a series from the moment the
action is done, its files listed after the tree. --json prints what the
app sends.

record stops after --for, or at Ctrl+C; --area x,y,w,h records a part of
the screen, in its logical pixels. Run it in the background to record
what an agent does.
''';

Future<void> main(List<String> arguments) async {
  final options = <String, String>{};
  final args = <String>[];
  for (var i = 0; i < arguments.length; i++) {
    switch (arguments[i]) {
      case '--json':
        options['json'] = '';
      case '--every' || '--for' || '--area' when i + 1 < arguments.length:
        options[arguments[i].substring(2)] = arguments[++i];
      case final arg:
        args.add(arg);
    }
  }
  final (every, during) = (int.tryParse(options['every'] ?? ''), int.tryParse(options['for'] ?? ''));
  if ((every == null) != (during == null) && args.firstOrNull != 'record') {
    stderr.writeln('klaku: a series takes --every and --for, both in milliseconds');
    exitCode = 64;
    return;
  }
  void show(Map<String, Object?> answer) => stdout.write(
        options.containsKey('json') ? '${const JsonEncoder.withIndent('  ').convert(answer)}\n' : AgentClient.describe(answer),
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
      case ['record', final file] when during != null:
        final area = switch (options['area']?.split(',').map(int.tryParse).toList()) {
          null => null,
          [final int x, final int y, final int width, final int height] => (x: x, y: y, width: width, height: height),
          _ => throw AgentFailure('--area is x,y,width,height'),
        };
        final stop = Completer<void>();
        final signals = [
          for (final signal in [ProcessSignal.sigint, ProcessSignal.sigterm])
            signal.watch().listen((_) => stop.isCompleted ? null : stop.complete()),
        ];
        try {
          stdout.writeln(await ScreenRecording.record(file, during: Duration(milliseconds: during), stop: stop.future, area: area));
        } finally {
          for (final s in signals) {
            await s.cancel();
          }
        }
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

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/src/agent_client.dart';
import 'package:klaku_agent/src/mcp_server.dart';

void main() {
  /// The server's replies to [messages], one for each message that has an id.
  ///
  /// The apps open to agents are [apps], which answer [ask].
  Future<List<Map<String, Object?>>> exchange(
    List<Map<String, Object?>> messages, {
    List<String> apps = const [],
    Future<Map<String, Object?>> Function(String app, Map<String, Object?> request)? ask,
  }) async {
    final out = StringBuffer();
    final input = Stream.value(utf8.encode(messages.map((m) => '${jsonEncode({'jsonrpc': '2.0', ...m})}\n').join()));
    await serveMcp(
      input,
      out,
      apps: () async => apps,
      ask: ask ?? (app, request) async => throw AgentFailure('no app "$app" open to agents'),
    );
    return [for (final line in const LineSplitter().convert(out.toString())) jsonDecode(line) as Map<String, Object?>];
  }

  test('starts, says what it is, and lists its tools', () async {
    final replies = await exchange([
      {
        'id': 1,
        'method': 'initialize',
        'params': {
          'protocolVersion': '2025-06-18',
          'capabilities': <String, Object?>{},
          'clientInfo': {'name': 'test', 'version': '0'},
        },
      },
      {'method': 'notifications/initialized'},
      {'id': 2, 'method': 'tools/list'},
    ]);
    expect(replies, hasLength(2));
    final init = replies[0]['result'] as Map;
    expect(init['protocolVersion'], '2025-06-18');
    expect(init['capabilities'], {
      'tools': {'listChanged': true},
    });
    final tools = (replies[1]['result'] as Map)['tools'] as List;
    expect([for (final t in tools) (t as Map)['name']], ['klaku_apps', 'klaku_tree', 'klaku_screenshot', 'klaku_act']);
  });

  test('answers a version it does not know with its own', () async {
    final replies = await exchange([
      {
        'id': 1,
        'method': 'initialize',
        'params': {'protocolVersion': '1999-01-01'},
      },
    ]);
    expect((replies.single['result'] as Map)['protocolVersion'], '2025-06-18');
  });

  test('a tool that cannot be done says why, as its result', () async {
    final replies = await exchange([
      {
        'id': 1,
        'method': 'tools/call',
        'params': {
          'name': 'klaku_act',
          'arguments': {'app': 'calculator'},
        },
      },
    ]);
    final result = replies.single['result'] as Map;
    expect(result['isError'], isTrue);
    expect(((result['content'] as List).single as Map)['text'], 'klaku_act needs "node"');
  });

  test('a method it does not have is an error', () async {
    final replies = await exchange([
      {'id': 7, 'method': 'resources/list'},
    ]);
    expect(replies.single['id'], 7);
    expect((replies.single['error'] as Map)['code'], -32601);
  });

  test('each app\'s commands are tools of their own, with hints from what they do', () async {
    final asked = <Map<String, Object?>>[];
    final replies = await exchange(
      [
        {'id': 1, 'method': 'tools/list'},
        {
          'id': 2,
          'method': 'tools/call',
          'params': {
            'name': 'calculator_evaluate',
            'arguments': {'sum': '1+2'},
          },
        },
      ],
      apps: ['calculator.4242'],
      ask: (app, request) async {
        asked.add({'app': app, ...request});
        return switch (request['op']) {
          'commands' => {
            'commands': [
              {
                'id': 'evaluate',
                'description': 'Works out a sum.',
                'effect': 'read',
                'inputSchema': {'type': 'object', 'properties': <String, Object?>{}},
                'outputSchema': {'type': 'object'},
                'enabled': true,
              },
              {
                'id': 'clear_tape',
                'description': 'Clears the tape.',
                'effect': 'destroy',
                'inputSchema': {'type': 'object', 'properties': <String, Object?>{}},
                'enabled': true,
              },
            ],
          },
          _ => {
            'result': {'result': '3'},
          },
        };
      },
    );
    final tools = {
      for (final tool in ((replies[0]['result'] as Map)['tools'] as List).cast<Map<String, Object?>>())
        tool['name']: tool,
    };
    expect(tools['calculator_evaluate']?['annotations'], {'readOnlyHint': true});
    expect(tools['calculator_clear_tape']?['annotations'], {'readOnlyHint': false, 'destructiveHint': true});
    expect((replies[1]['result'] as Map)['structuredContent'], {'result': '3'});
    expect(asked.last, {
      'app': 'calculator.4242',
      'op': 'do',
      'command': 'evaluate',
      'args': {'sum': '1+2'},
    });
  });

  test('tells the client its tools changed when an app starts', () async {
    final out = StringBuffer();
    final input = StreamController<List<int>>();
    var apps = <String>[];
    final served = serveMcp(
      input.stream,
      out,
      apps: () async => apps,
      ask: (app, request) async => {'commands': <Object?>[]},
      watch: const Duration(milliseconds: 10),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(out.toString(), isEmpty);
    apps = ['files.1'];
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await input.close();
    await served;
    expect(out.toString(), contains('notifications/tools/list_changed'));
  });
}

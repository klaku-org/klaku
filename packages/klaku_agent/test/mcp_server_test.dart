import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/src/mcp_server.dart';

void main() {
  /// The server's replies to [messages], one for each message that has an id.
  Future<List<Map<String, Object?>>> exchange(List<Map<String, Object?>> messages) async {
    final out = StringBuffer();
    final input = Stream.value(utf8.encode(messages.map((m) => '${jsonEncode({'jsonrpc': '2.0', ...m})}\n').join()));
    await serveMcp(input, out);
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
    expect(init['capabilities'], {'tools': <String, Object?>{}});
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
}

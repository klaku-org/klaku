import 'dart:async';
import 'dart:convert';

import 'agent_client.dart';

/// The Klaku apps open to agents as an MCP server: JSON-RPC a line each way,
/// over [input] and [output] (stdin and stdout), with three tools, `apps`,
/// `tree` and `act`, over [AgentClient]. Ends when [input] does.
Future<void> serveMcp(Stream<List<int>> input, StringSink output) async {
  void send(Map<String, Object?> message) => output.writeln(jsonEncode({'jsonrpc': '2.0', ...message}));

  await for (final line in input.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.trim().isEmpty) continue;
    Object? id;
    try {
      final message = jsonDecode(line) as Map<String, Object?>;
      id = message['id'];
      final result = await _handle(message['method'] as String?, (message['params'] as Map?)?.cast<String, Object?>() ?? const {});
      // A notification is answered by nothing.
      if (id != null) send({'id': id, 'result': result});
    } on _RpcError catch (e) {
      if (id != null) send({'id': id, 'error': {'code': e.code, 'message': e.message}});
    } on FormatException catch (e) {
      send({'id': null, 'error': {'code': -32700, 'message': 'Parse error: ${e.message}'}});
    }
  }
}

const _protocolVersions = ['2025-06-18', '2025-03-26', '2024-11-05'];

const _instructions = '''
Klaku apps (Notes, Calculator, Launcher, Keyboard) running on this desktop, read and used through their semantics tree, the tree a screen reader reads. An app is open to agents only when the user started it with KLAKU_AGENT=1; klaku_apps lists those. klaku_tree shows an app's windows a node a line: role, id, #identifier, "label", = "value", (state), [actions]. klaku_act does an action on a node and returns the tree after it. Name nodes by their #identifier where they have one (ids change as the app redraws). Not apps on a phone: the agent is a desktop's alone.''';

Future<Map<String, Object?>> _handle(String? method, Map<String, Object?> params) async {
  switch (method) {
    case 'initialize':
      final asked = params['protocolVersion'];
      return {
        'protocolVersion': _protocolVersions.contains(asked) ? asked : _protocolVersions.first,
        'capabilities': {'tools': <String, Object?>{}},
        'serverInfo': {'name': 'klaku', 'version': '0.1.0'},
        'instructions': _instructions,
      };
    case 'ping' || 'notifications/initialized' || 'notifications/cancelled':
      return const {};
    case 'tools/list':
      return {'tools': _tools};
    case 'tools/call':
      final arguments = (params['arguments'] as Map?)?.cast<String, Object?>() ?? const {};
      try {
        return _text(await _call(params['name'] as String?, arguments));
      } on AgentFailure catch (e) {
        return _text(e.message, error: true);
      }
    default:
      throw _RpcError(-32601, 'Method not found: $method');
  }
}

Future<String> _call(String? tool, Map<String, Object?> arguments) async {
  String argument(String name) => switch (arguments[name]) {
        final String value when value.isNotEmpty => value,
        _ => throw AgentFailure('$tool needs "$name"'),
      };
  switch (tool) {
    case 'klaku_apps':
      final apps = await AgentClient.apps();
      return apps.isEmpty ? 'No Klaku app is open to agents. One is when started with KLAKU_AGENT=1.' : apps.join('\n');
    case 'klaku_tree':
      return AgentClient.describe(await AgentClient.ask(argument('app'), {'op': 'tree'}));
    case 'klaku_act':
      final text = arguments['text'];
      return AgentClient.describe(
        await AgentClient.ask(argument('app'), {
          'op': 'act',
          'node': argument('node'),
          'action': argument('action'),
          if (text is String) 'argument': text,
        }),
      );
    default:
      throw _RpcError(-32602, 'No tool $tool');
  }
}

Map<String, Object?> _text(String text, {bool error = false}) => {
      'content': [
        {'type': 'text', 'text': text},
      ],
      if (error) 'isError': true,
    };

const _app = {'type': 'string', 'description': 'The app: its name, "calculator", or name.pid from klaku_apps where two are running.'};

const _tools = [
  {
    'name': 'klaku_apps',
    'title': 'Klaku apps',
    'description': 'Lists the Klaku apps open to agents, a name.pid a line.',
    'inputSchema': {'type': 'object', 'properties': <String, Object?>{}},
    'annotations': {'readOnlyHint': true},
  },
  {
    'name': 'klaku_tree',
    'title': 'Read a Klaku app',
    'description': "What is in a Klaku app's windows, as a screen reader has it: a node a line, nested, "
        'as role id #identifier "label" = "value" (state) [actions].',
    'inputSchema': {
      'type': 'object',
      'properties': {'app': _app},
      'required': ['app'],
    },
    'annotations': {'readOnlyHint': true},
  },
  {
    'name': 'klaku_act',
    'title': 'Act in a Klaku app',
    'description': 'Does an action on a node of a Klaku app, as a screen reader would, without the pointer or '
        'keyboard, then returns the tree after it, as klaku_tree does.',
    'inputSchema': {
      'type': 'object',
      'properties': {
        'app': _app,
        'node': {
          'type': 'string',
          'description': 'The node: its #identifier without the #, best, or its id, or its label.',
        },
        'action': {
          'type': 'string',
          'description': 'One the node lists in its [actions]: tap, longPress, setText, increase, decrease, '
              'scrollUp, scrollDown, focus… or a custom one, such as "Move up".',
        },
        'text': {'type': 'string', 'description': 'The text, for setText: it replaces what the field holds.'},
      },
      'required': ['app', 'node', 'action'],
    },
    'annotations': {'destructiveHint': true},
  },
];

class _RpcError implements Exception {
  _RpcError(this.code, this.message);

  final int code;
  final String message;
}

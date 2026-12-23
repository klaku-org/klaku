import 'dart:async';
import 'dart:convert';

import 'agent_client.dart';

/// Serves the Klaku apps open to agents as an MCP server: line-delimited
/// JSON-RPC over [input] and [output] (stdin and stdout), with four tools,
/// `apps`, `tree`, `screenshot` and `act`, and a tool for each command of each
/// app open to agents, named `<app>_<command>`. [apps] lists the apps and
/// [ask] sends one a request, [AgentClient]'s unless given. Each [watch], it
/// looks at which apps are open, and tells the client the tools changed when
/// they did. Returns when [input] closes.
Future<void> serveMcp(
  Stream<List<int>> input,
  StringSink output, {
  Future<List<String>> Function() apps = AgentClient.apps,
  Future<Map<String, Object?>> Function(String app, Map<String, Object?> request) ask = AgentClient.ask,
  Duration? watch,
}) async {
  void send(Map<String, Object?> message) => output.writeln(jsonEncode({'jsonrpc': '2.0', ...message}));
  final server = _Server(apps, ask);

  Timer? watching;
  if (watch != null) {
    var open = await apps();
    watching = Timer.periodic(watch, (_) async {
      final now = await apps();
      if (now.join(' ') == open.join(' ')) return;
      open = now;
      server.forget();
      send({'method': 'notifications/tools/list_changed'});
    });
  }

  await for (final line in input.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.trim().isEmpty) continue;
    Object? id;
    try {
      final message = jsonDecode(line) as Map<String, Object?>;
      id = message['id'];
      final result = await server.handle(
        message['method'] as String?,
        (message['params'] as Map?)?.cast<String, Object?>() ?? const {},
      );
      // A notification is answered by nothing.
      if (id != null) send({'id': id, 'result': result});
    } on _RpcError catch (e) {
      if (id != null) {
        send({
          'id': id,
          'error': {'code': e.code, 'message': e.message},
        });
      }
    } on FormatException catch (e) {
      send({
        'id': null,
        'error': {'code': -32700, 'message': 'Parse error: ${e.message}'},
      });
    }
  }
  watching?.cancel();
}

const _protocolVersions = ['2025-06-18', '2025-03-26', '2024-11-05'];

const _instructions = '''
Klaku apps (Calculator, Connect, Files, Keyboard, the desktop) running on this desktop, or on a phone on USB, read and used through their semantics tree, the tree a screen reader reads, and seen as drawn. An app is open to agents only when the user started it with KLAKU_AGENT=1 (on a phone, after `adb shell setprop debug.klaku.agent 1`, which a restart of the phone clears); klaku_apps lists those, a phone's as name.pid@serial. klaku_tree shows an app's windows a node a line: role, id, #identifier, "label", = "value", (state), [actions]. klaku_screenshot shows each window as drawn, to see how it looks, or a series of pictures with every and for (milliseconds), as klaku_act can after its action, to see a transition. klaku_act does an action on a node and returns the tree after it. Name nodes by their #identifier where they have one (ids change as the app redraws). Better than pressing: each app's commands are tools of their own, named <app>_<command> (calculator_evaluate), which do what the app does by name and answer in JSON; they come and go as apps start and stop. A command that destroys asks the person in the app first. A thing a command takes, such as a file or a device, is shown in the tree as #<kind>:<id>, and taken by that id.''';

/// An app's command, as a tool: the app to ask, and the command's id.
typedef _CommandTool = ({String app, String command, Map<String, Object?> tool});

class _Server {
  _Server(this.apps, this.ask);

  final Future<List<String>> Function() apps;
  final Future<Map<String, Object?>> Function(String app, Map<String, Object?> request) ask;

  /// The apps' commands as tools, by tool name, as last read.
  Map<String, _CommandTool>? _commands;

  /// Forgets the commands read, for the next list to read them again.
  void forget() => _commands = null;

  Future<Map<String, _CommandTool>> _commandTools() async => _commands ??= {
    for (final app in await apps())
      for (final tool in await _toolsOf(app)) tool.tool['name']! as String: tool,
  };

  /// [app]'s commands as tools, or none if it does not answer.
  Future<List<_CommandTool>> _toolsOf(String app) async {
    // The app's name without its process, `files` for `files.4242@serial`,
    // which names its tools and which [ask] finds it by.
    final name = app.split('@').first.split('.').first;
    try {
      final answer = await ask(app, {'op': 'commands'});
      return [
        for (final command in (answer['commands'] as List).cast<Map<String, Object?>>())
          (app: app, command: command['id']! as String, tool: _commandTool(name, app, command)),
      ];
    } on AgentFailure {
      return const [];
    }
  }

  Future<Map<String, Object?>> handle(String? method, Map<String, Object?> params) async {
    switch (method) {
      case 'initialize':
        final asked = params['protocolVersion'];
        return {
          'protocolVersion': _protocolVersions.contains(asked) ? asked : _protocolVersions.first,
          'capabilities': {
            'tools': {'listChanged': true},
          },
          'serverInfo': {'name': 'klaku', 'version': '0.1.0'},
          'instructions': _instructions,
        };
      case 'ping' || 'notifications/initialized' || 'notifications/cancelled':
        return const {};
      case 'tools/list':
        return {
          'tools': [..._tools, for (final command in (await _commandTools()).values) command.tool],
        };
      case 'tools/call':
        final name = params['name'] as String?;
        final arguments = (params['arguments'] as Map?)?.cast<String, Object?>() ?? const {};
        try {
          if ((await _commandTools())[name] case final command?) return await _do(command, arguments);
          return {'content': await _call(name, arguments)};
        } on AgentFailure catch (e) {
          return _text(e.message, error: true);
        }
      default:
        throw _RpcError(-32601, 'Method not found: $method');
    }
  }

  /// Does [command] with [arguments]: its answer as JSON text, and as
  /// structured content where it is an object.
  Future<Map<String, Object?>> _do(_CommandTool command, Map<String, Object?> arguments) async {
    final answer = await ask(command.app, {'op': 'do', 'command': command.command, 'args': arguments});
    final result = answer['result'];
    return {
      'content': [_content(jsonEncode(result))],
      if (result is Map && command.tool.containsKey('outputSchema')) 'structuredContent': result,
    };
  }

  Future<List<Map<String, Object?>>> _call(String? tool, Map<String, Object?> arguments) async {
    String argument(String name) => switch (arguments[name]) {
      final String value when value.isNotEmpty => value,
      _ => throw AgentFailure('$tool needs "$name"'),
    };
    switch (tool) {
      case 'klaku_apps':
        final apps = await this.apps();
        return [
          _content(
            apps.isEmpty
                ? 'No Klaku app is open to agents. One is when started with KLAKU_AGENT=1; on a phone, after adb shell setprop debug.klaku.agent 1.'
                : apps.join('\n'),
          ),
        ];
      case 'klaku_tree':
        return [
          _content(AgentClient.describe(await ask(argument('app'), {'op': 'tree'}))),
        ];
      case 'klaku_screenshot':
        final answer = await ask(argument('app'), {'op': 'screenshot', ..._shots(arguments)});
        return _images(answer);
      case 'klaku_act':
        final text = arguments['text'];
        final answer = await ask(argument('app'), {
          'op': 'act',
          'node': argument('node'),
          'action': argument('action'),
          if (text is String) 'argument': text,
          ..._shots(arguments),
        });
        return [_content(AgentClient.describe(answer)), ..._images(answer)];
      default:
        throw _RpcError(-32602, 'No tool $tool');
    }
  }
}

Map<String, Object?> _content(String text) => {'type': 'text', 'text': text};

/// The screenshot options in a tool call's [arguments]: `longest`, plus `every`
/// and `for` for a series.
Map<String, Object?> _shots(Map<String, Object?> arguments) => {
  for (final name in ['longest', 'every', 'for'])
    if (arguments[name] case final int value) name: value,
};

/// The screenshots in [answer] as MCP content: a text item describing each one
/// (window, size and, in a series, time), followed by the image.
List<Map<String, Object?>> _images(Map<String, Object?> answer) => [
  for (final shot in (answer['shots'] as List? ?? const []).cast<Map<String, Object?>>()) ...[
    _content(
      [
        '${answer['app']}.${answer['pid']}, window ${shot['window']}, ${shot['width']}×${shot['height']}',
        if (shot['t'] case final int t) ', at ${t}ms',
      ].join(),
    ),
    {'type': 'image', 'data': shot['png'], 'mimeType': 'image/png'},
  ],
];

Map<String, Object?> _text(String text, {bool error = false}) => {
  'content': [_content(text)],
  if (error) 'isError': true,
};

const _app = {
  'type': 'string',
  'description': 'The app: its name, "calculator", or name.pid from klaku_apps where two are running (name.pid@serial on a phone).',
};

/// Schema for the screenshot-series arguments, for animations.
const _series = {
  'every': {'type': 'integer', 'description': 'With "for": a picture each this many milliseconds, for what moves.'},
  'for': {'type': 'integer', 'description': 'With "every": for this many milliseconds; at most 40 pictures.'},
};

const _tools = [
  {
    'name': 'klaku_apps',
    'title': 'Klaku apps',
    'description': 'Lists the Klaku apps open to agents, a name.pid a line (name.pid@serial on a phone).',
    'inputSchema': {'type': 'object', 'properties': <String, Object?>{}},
    'annotations': {'readOnlyHint': true},
  },
  {
    'name': 'klaku_tree',
    'title': 'Read a Klaku app',
    'description':
        "What is in a Klaku app's windows, as a screen reader has it: a node a line, nested, "
        'as role id #identifier "label" = "value" (state) [actions].',
    'inputSchema': {
      'type': 'object',
      'properties': {'app': _app},
      'required': ['app'],
    },
    'annotations': {'readOnlyHint': true},
  },
  {
    'name': 'klaku_screenshot',
    'title': 'See a Klaku app',
    'description':
        "Each of a Klaku app's windows as it is drawn, a PNG: how it looks, which the tree does not say; "
        'with "every" and "for", a series of them, for what moves.',
    'inputSchema': {
      'type': 'object',
      'properties': {
        'app': _app,
        'longest': {
          'type': 'integer',
          'description': 'The longest side in pixels, at most; 1600 unless given, 800 in a series.',
        },
        ..._series,
      },
      'required': ['app'],
    },
    'annotations': {'readOnlyHint': true},
  },
  {
    'name': 'klaku_act',
    'title': 'Act in a Klaku app',
    'description':
        'Does an action on a node of a Klaku app, as a screen reader would, without the pointer or '
        'keyboard, then returns the tree after it, as klaku_tree does; with "every" and "for", pictures of '
        'what the action sets moving, from the moment it is done.',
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
          'description':
              'One the node lists in its [actions]: tap, longPress, setText, increase, decrease, '
              'scrollUp, scrollDown, focus… or a custom one, such as "Move up".',
        },
        'text': {'type': 'string', 'description': 'The text, for setText: it replaces what the field holds.'},
        ..._series,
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

/// [command] of the app [app] (named [name] without its process) as a tool,
/// with the hints its effect gives.
Map<String, Object?> _commandTool(String name, String app, Map<String, Object?> command) {
  final output = command['outputSchema'];
  return {
    'name': '${name}_${command['id']}',
    'title': '${command['id']} in $name',
    'description': '${command['description']} (In the Klaku app $app.)',
    'inputSchema': command['inputSchema'],
    if (output is Map && output['type'] == 'object') 'outputSchema': output,
    'annotations': switch (command['effect']) {
      'read' => {'readOnlyHint': true},
      'destroy' => {'readOnlyHint': false, 'destructiveHint': true},
      _ => {'readOnlyHint': false, 'destructiveHint': false},
    },
  };
}

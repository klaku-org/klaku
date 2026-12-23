import 'dart:convert';
import 'dart:io';

import 'package:flutter/semantics.dart';

import 'agent_dir.dart';
import 'commands.dart';
import 'screenshots.dart';
import 'semantics_tree.dart';

/// One socket per engine, shared by all of its windows.
Future<void>? _listening;

Future<void> listen(String app) => _listening ??= _listen(app);

Future<void> _listen(String app) async {
  // Never under `flutter test`, whatever the environment says: a test is
  // not the user's app, and a socket left open would keep it running.
  if (Platform.environment.containsKey('FLUTTER_TEST') || !await _asked()) return;
  try {
    final (server, where) = Platform.isAndroid ? await _bindAbstract(app) : await _bindFile(app);
    server.listen((client) => _serve(app, client));
    stderr.writeln('klaku-$app: open to agents on $where');
  } on SocketException catch (e) {
    stderr.writeln('klaku-$app: could not listen for agents: ${e.message}');
  }
}

/// Whether the user enabled agent access: `KLAKU_AGENT=1` on the desktop. On a
/// phone, which starts apps without a user environment, it's
/// `adb shell setprop debug.klaku.agent 1`, which only a computer trusted over
/// USB can set, and which a reboot clears.
Future<bool> _asked() async {
  if (!Platform.isAndroid) return Platform.environment['KLAKU_AGENT'] == '1';
  try {
    final prop = await Process.run('getprop', ['debug.klaku.agent']);
    return '${prop.stdout}'.trim() == '1';
  } on ProcessException {
    return false;
  }
}

/// Binds a socket file in [agentDir], named like `calculator.4242.sock`.
Future<(ServerSocket, String)> _bindFile(String app) async {
  final dir = agentDir();
  await dir.create(recursive: true);
  final socket = File('${dir.path}/$app.$pid.sock');
  if (socket.existsSync()) socket.deleteSync();
  return (await ServerSocket.bind(InternetAddress(socket.path, type: InternetAddressType.unix), 0), socket.path);
}

/// On a phone, binds an abstract socket (a name with no file), like
/// `klaku-agent.keyboard.4242`: the app's files are private, and `adb forward`
/// can only reach a socket by name. Two engines of one app can share a process
/// (the keyboard and its setup app), so the second takes the next name,
/// `….4242.2`.
Future<(ServerSocket, String)> _bindAbstract(String app) async {
  final name = 'klaku-agent.$app.$pid';
  for (var n = 1; ; n++) {
    final address = n == 1 ? name : '$name.$n';
    try {
      return (await ServerSocket.bind(InternetAddress('@$address', type: InternetAddressType.unix), 0), '@$address');
    } on SocketException {
      if (n == 4) rethrow;
    }
  }
}

/// Answers [client]'s requests one line at a time, in order, keeping the
/// semantics tree enabled while connected, since Flutter only builds it when
/// something is reading it.
void _serve(String app, Socket client) {
  final handle = SemanticsBinding.instance.ensureSemantics();
  client
      .cast<List<int>>()
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .asyncMap((line) => _answer(app, line))
      .listen(
        (reply) => client.writeln(jsonEncode(reply)),
        onError: (Object _) {},
        onDone: () {
          handle.dispose();
          client.close();
        },
        cancelOnError: true,
      );
}

/// Handles one request line and returns the reply:
///
/// - `{"op": "tree"}` returns the semantics tree.
/// - `{"op": "act", "node": "key.7", "action": "tap"}` performs the action,
///   with an `"argument"` for actions that take one, and returns the tree
///   afterwards.
/// - `{"op": "screenshot"}` returns each window as a base64 PNG; `"longest"`
///   caps the longest side in pixels (default 1600).
///
/// - `{"op": "commands"}` returns what the app can do now, each command's id,
///   description, effect, argument and result schemas, and whether it can be
///   done now.
/// - `{"op": "do", "command": "evaluate", "args": {"sum": "1+2"}}` does it,
///   asking the person first where it destroys, and returns what it answers
///   as `"result"`.
///
/// `"every"` and `"for"` (milliseconds) turn a screenshot into a series, for
/// animations. On an `act`, the series starts when the action is performed and
/// is returned alongside the tree.
Future<Map<String, Object?>> _answer(String app, String line) async {
  try {
    final request = jsonDecode(line);
    List<Map<String, Object?>>? shots;
    switch (request) {
      case {'op': 'tree'}:
        break;
      case {'op': 'act', 'node': final Object node, 'action': final String action}:
        await SemanticsTree.settled();
        await SemanticsTree.act('$node', action, argument: request['argument']);
        shots = await _series(request);
      case {'op': 'commands'}:
        return {
          'app': app,
          'pid': pid,
          'commands': [for (final command in CommandRegistry.instance.commands) command.describe()],
        };
      case {'op': 'do', 'command': final String command}:
        final arguments = switch (request['args']) {
          null => const <String, Object?>{},
          final Map<String, Object?> args => args,
          _ => throw AgentError('"args" is an object of the arguments by name'),
        };
        try {
          return {'app': app, 'pid': pid, 'result': await CommandRegistry.instance.run(command, arguments)};
        } on CommandError catch (e) {
          return {'error': e.message};
        }
      case {'op': 'screenshot'}:
        await SemanticsTree.settled();
        return {
          'app': app,
          'pid': pid,
          'shots': await _series(request) ?? await Screenshots.windows(longest: _longest(request) ?? 1600),
        };
      default:
        throw AgentError('Not a request: $line');
    }
    await SemanticsTree.settled();
    return {'app': app, 'pid': pid, 'windows': SemanticsTree.windows(), 'shots': ?shots};
  } on AgentError catch (e) {
    return {'error': e.message};
  } on FormatException catch (e) {
    return {'error': 'Not JSON: ${e.message}'};
  }
}

int? _longest(Map<Object?, Object?> request) => switch (request['longest']) {
  final int n when n > 0 => n,
  _ => null,
};

/// The screenshot series [request] asks for with `"every"` and `"for"`, or null
/// if it doesn't.
Future<List<Map<String, Object?>>?> _series(Map<Object?, Object?> request) async =>
    switch ((request['every'], request['for'])) {
      (final int every, final int during) when every > 0 && during >= 0 => await Screenshots.series(
        every: Duration(milliseconds: every),
        during: Duration(milliseconds: during),
        longest: _longest(request) ?? 800,
      ),
      (null, null) => null,
      _ => throw AgentError('A series takes "every" and "for", both in milliseconds'),
    };

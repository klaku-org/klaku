import 'dart:convert';
import 'dart:io';

import 'package:flutter/semantics.dart';

import 'agent_dir.dart';
import 'screenshots.dart';
import 'semantics_tree.dart';

/// Once an engine, however many windows ask: the one socket serves them all.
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

/// Whether the user asked for the app to be open to agents: `KLAKU_AGENT=1`
/// on the desktop; on a phone, which starts apps with no environment of
/// theirs, `adb shell setprop debug.klaku.agent 1`, which only the computer
/// it trusts over USB can set, and which a restart clears.
Future<bool> _asked() async {
  if (!Platform.isAndroid) return Platform.environment['KLAKU_AGENT'] == '1';
  try {
    final prop = await Process.run('getprop', ['debug.klaku.agent']);
    return '${prop.stdout}'.trim() == '1';
  } on ProcessException {
    return false;
  }
}

/// A socket file in [agentDir], `calculator.4242.sock`.
Future<(ServerSocket, String)> _bindFile(String app) async {
  final dir = agentDir();
  await dir.create(recursive: true);
  final socket = File('${dir.path}/$app.$pid.sock');
  if (socket.existsSync()) socket.deleteSync();
  return (await ServerSocket.bind(InternetAddress(socket.path, type: InternetAddressType.unix), 0), socket.path);
}

/// On a phone, a socket with a name and no file, `klaku-agent.keyboard.4242`:
/// an app's files are its own, and `adb forward` reaches only a name. Two
/// engines of an app share its process (the keyboard and the app that sets
/// it up), so the second takes the next name, `….4242.2`.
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

/// Answers [client] a request a line, in turn, with the semantics tree on
/// while it is connected: Flutter builds it only for someone reading.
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

/// `{"op": "tree"}`, or `{"op": "act", "node": "key.7", "action": "tap"}`
/// with an `"argument"` for an action that takes one: the tree, after.
/// `{"op": "screenshot"}`: each window as drawn, a PNG in base64, with a
/// `"longest"` side in pixels where it should be smaller than 1600.
/// `"every"` and `"for"`, in milliseconds, make it a series, for what moves;
/// on an `act`, a series from the moment the action is done, beside the tree.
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

/// The series [request] asks for, with `"every"` and `"for"`, or null.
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

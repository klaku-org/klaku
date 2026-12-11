import 'dart:convert';
import 'dart:io';

import 'package:flutter/semantics.dart';

import 'agent_dir.dart';
import 'semantics_tree.dart';

/// Once a process, however many windows ask: the one socket serves them all.
Future<void>? _listening;

Future<void> listen(String app) => _listening ??= _listen(app);

Future<void> _listen(String app) async {
  final env = Platform.environment;
  // Never under `flutter test`, whatever the environment says: a test is
  // not the user's app, and a socket left open would keep it running.
  if (env['KLAKU_AGENT'] != '1' || env.containsKey('FLUTTER_TEST')) return;
  final dir = agentDir();
  await dir.create(recursive: true);
  final socket = File('${dir.path}/$app.$pid.sock');
  if (socket.existsSync()) socket.deleteSync();
  try {
    final server = await ServerSocket.bind(InternetAddress(socket.path, type: InternetAddressType.unix), 0);
    server.listen((client) => _serve(app, client));
    stderr.writeln('klaku-$app: open to agents on ${socket.path}');
  } on SocketException catch (e) {
    stderr.writeln('klaku-$app: could not listen for agents on ${socket.path}: ${e.message}');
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
Future<Map<String, Object?>> _answer(String app, String line) async {
  try {
    final request = jsonDecode(line);
    switch (request) {
      case {'op': 'tree'}:
        break;
      case {'op': 'act', 'node': final Object node, 'action': final String action}:
        await SemanticsTree.settled();
        await SemanticsTree.act('$node', action, argument: request['argument']);
      default:
        throw AgentError('Not a request: $line');
    }
    await SemanticsTree.settled();
    return {'app': app, 'pid': pid, 'windows': SemanticsTree.windows()};
  } on AgentError catch (e) {
    return {'error': e.message};
  } on FormatException catch (e) {
    return {'error': 'Not JSON: ${e.message}'};
  }
}

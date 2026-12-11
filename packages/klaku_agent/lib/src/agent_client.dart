import 'dart:convert';
import 'dart:io';

import 'agent_dir.dart';

/// The agent's side: the apps open to agents, and asking one of them.
/// Plain Dart, for the `klaku` command and its MCP server.
abstract final class AgentClient {
  /// The apps listening, by name, `calculator.4242`. A socket that takes no
  /// connection was left by an app that has gone, and is taken away.
  static Future<List<String>> apps() async => [for (final app in await _apps()) app.name];

  /// Sends [request] to the app [name] answers to, `calculator` or
  /// `calculator.4242`, and returns its answer: the app and its windows'
  /// trees. Throws an [AgentFailure] for what the app could not do.
  static Future<Map<String, Object?>> ask(String name, Map<String, Object?> request) async {
    final apps = await _apps();
    final matches = apps.where((a) => a.name == name || a.name.split('.').first == name).toList();
    if (matches.isEmpty) {
      throw AgentFailure(
        'no app "$name" open to agents; '
        '${apps.isEmpty ? 'none is (an app opens with KLAKU_AGENT=1)' : 'there is ${apps.map((a) => a.name).join(', ')}'}',
      );
    }
    if (matches.length > 1) throw AgentFailure('${matches.length} apps answer to "$name": ${matches.map((a) => a.name).join(', ')}');
    final app = matches.single;
    final socket = await Socket.connect(InternetAddress(app.socket.path, type: InternetAddressType.unix), 0);
    socket.writeln(jsonEncode(request));
    final reply = await socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .cast<String?>()
        .firstWhere((_) => true, orElse: () => null);
    socket.destroy();
    // As it does when the action was to close it.
    if (reply == null) throw AgentFailure('${app.name} ended without answering');
    final answer = jsonDecode(reply) as Map<String, Object?>;
    if (answer['error'] case final String error) throw AgentFailure(error);
    return answer;
  }

  /// [ask]'s answer as text, a node a line as it would be said, nested:
  /// `button 12 #key.7 "7" [tap]`.
  static String describe(Map<String, Object?> answer) {
    final out = StringBuffer();
    void nodes(List<Map<String, Object?>> list, String indent) {
      for (final node in list) {
        final parts = [
          '${node['role'] ?? 'group'} ${node['id']}',
          if (node['identifier'] case final String id) '#$id',
          if (node['label'] case final String label) jsonEncode(label),
          if (node['value'] case final String value) '= ${jsonEncode(value)}',
          if (node['hint'] case final String hint) '(hint ${jsonEncode(hint)})',
          if (node['state'] case final List state) '(${state.join(', ')})',
          if (node['actions'] case final List actions) '[${actions.join(', ')}]',
        ];
        out.writeln('$indent${parts.join(' ')}');
        if (node['children'] case final List children) nodes(children.cast(), '$indent  ');
      }
    }

    for (final window in (answer['windows'] as List).cast<Map<String, Object?>>()) {
      out.writeln('${answer['app']}.${answer['pid']}, window ${window['window']}');
      nodes((window['nodes'] as List).cast(), '  ');
    }
    return out.toString();
  }

  static Future<List<({String name, File socket})>> _apps() async {
    final dir = agentDir();
    if (!dir.existsSync()) return const [];
    final apps = <({String name, File socket})>[];
    for (final socket in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.sock'))) {
      try {
        final connection = await Socket.connect(InternetAddress(socket.path, type: InternetAddressType.unix), 0);
        connection.destroy();
      } on SocketException {
        try {
          socket.deleteSync();
        } on FileSystemException {
          // Someone else's to clear.
        }
        continue;
      }
      final file = socket.uri.pathSegments.last;
      apps.add((name: file.substring(0, file.length - '.sock'.length), socket: socket));
    }
    apps.sort((a, b) => a.name.compareTo(b.name));
    return apps;
  }
}

/// What an app could not do, or no app to do it.
class AgentFailure implements Exception {
  AgentFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

import 'dart:convert';
import 'dart:io';

import 'agent_dir.dart';

/// The agent side: lists the apps open to agents and sends them requests. Plain
/// Dart, used by the `klaku agent` command and its MCP server.
abstract final class AgentClient {
  /// The names of the listening apps: `calculator.4242` on this desktop, or
  /// `files.4242@<serial>` on a phone connected over USB (serial as
  /// `adb devices` lists it). Sockets that refuse connections were left behind
  /// by apps that have exited, and are deleted.
  static Future<List<String>> apps() async => [for (final app in await _apps()) app.name];

  /// Sends [request] to the app matching [name] (`calculator`,
  /// `calculator.4242`, `files@<serial>` or `files.4242@<serial>`) and returns
  /// its reply: the app and its windows' trees, or screenshots of them.
  ///
  /// Throws an [AgentFailure] if the app couldn't fulfil the request.
  static Future<Map<String, Object?>> ask(String name, Map<String, Object?> request) async {
    final apps = await _apps();
    final matches = apps.where((a) {
      // Without its process: `files`, or `files@<serial>` on a phone.
      final short = a.name.replaceFirst(RegExp(r'\.[\d.]+'), '');
      return name == a.name || name == short || name == short.split('@').first;
    }).toList();
    if (matches.isEmpty) {
      throw AgentFailure(
        'no app "$name" open to agents; '
        '${apps.isEmpty ? 'none is (an app opens with KLAKU_AGENT=1; on a phone, after adb shell setprop debug.klaku.agent 1)' : 'there is ${apps.map((a) => a.name).join(', ')}'}',
      );
    }
    if (matches.length > 1) {
      throw AgentFailure('${matches.length} apps answer to "$name": ${matches.map((a) => a.name).join(', ')}');
    }
    final app = matches.single;
    final (socket, close) = await app.connect();
    try {
      socket.writeln(jsonEncode(request));
      final reply = await socket
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .cast<String?>()
          .firstWhere((_) => true, orElse: () => null);
      // As it does when the action was to close it.
      if (reply == null) throw AgentFailure('${app.name} ended without answering');
      final answer = jsonDecode(reply) as Map<String, Object?>;
      if (answer['error'] case final String error) throw AgentFailure(error);
      return answer;
    } finally {
      socket.destroy();
      await close();
    }
  }

  /// Saves a PNG of each window of the app matching [name] into [folder], named
  /// like `calculator.4242.0.png`, with the longest side at most [longest]
  /// pixels. With [every] and [during] (milliseconds), saves a series instead,
  /// named like `calculator.4242.0.t0350.png`.
  static Future<List<File>> screenshot(String name, Directory folder, {int? longest, int? every, int? during}) async =>
      save(await ask(name, {'op': 'screenshot', 'longest': ?longest, 'every': ?every, 'for': ?during}), folder);

  /// Writes the screenshots in [answer] (from a `screenshot` request, or an
  /// `act` request with a series) into [folder], and returns the files in the
  /// order they were taken.
  static Future<List<File>> save(Map<String, Object?> answer, Directory folder) async {
    await folder.create(recursive: true);
    return [
      for (final shot in (answer['shots'] as List? ?? const []).cast<Map<String, Object?>>())
        await File(
          [
            '${folder.path}/${answer['app']}.${answer['pid']}.${shot['window']}',
            if (shot['t'] case final int t) '.t${'$t'.padLeft(4, '0')}',
            '.png',
          ].join(),
        ).writeAsBytes(base64Decode(shot['png']! as String)),
    ];
  }

  /// Formats [ask]'s reply as indented text, one node per line, e.g.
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
          if (node['state'] case final List<Object?> state) '(${state.join(', ')})',
          if (node['actions'] case final List<Object?> actions) '[${actions.join(', ')}]',
        ];
        out.writeln('$indent${parts.join(' ')}');
        if (node['children'] case final List<Object?> children) nodes(children.cast(), '$indent  ');
      }
    }

    for (final window in (answer['windows'] as List).cast<Map<String, Object?>>()) {
      out.writeln('${answer['app']}.${answer['pid']}, window ${window['window']}');
      nodes((window['nodes'] as List).cast(), '  ');
    }
    return out.toString();
  }

  /// Formats an app's commands, as `commands` answers them: each one's id,
  /// what it does to the world, and its description, then its arguments, one
  /// a line, a `?` after an optional one's name.
  static String describeCommands(Map<String, Object?> answer) {
    final out = StringBuffer();
    for (final command in (answer['commands'] as List).cast<Map<String, Object?>>()) {
      final enabled = command['enabled'] == false ? ', not now' : '';
      out.writeln('${command['id']} (${command['effect']}$enabled): ${command['description']}');
      final schema = (command['inputSchema'] as Map).cast<String, Object?>();
      final required = (schema['required'] as List? ?? const []).cast<String>();
      for (final MapEntry(key: name, value: arg) in (schema['properties'] as Map).cast<String, Object?>().entries) {
        final property = (arg! as Map).cast<String, Object?>();
        out.writeln('  $name${required.contains(name) ? '' : '?'} (${property['type']}): ${property['description']}');
      }
    }
    return out.toString();
  }

  static Future<List<_App>> _apps() async {
    final apps = [...await _desktopApps(), ...await _phoneApps()];
    apps.sort((a, b) => a.name.compareTo(b.name));
    return apps;
  }

  static Future<List<_App>> _desktopApps() async {
    final dir = agentDir();
    if (!dir.existsSync()) return const [];
    final apps = <_App>[];
    for (final socket in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.sock'))) {
      final address = InternetAddress(socket.path, type: InternetAddressType.unix);
      try {
        final connection = await Socket.connect(address, 0);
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
      apps.add((
        name: file.substring(0, file.length - '.sock'.length),
        connect: () async => (await Socket.connect(address, 0), () async {}),
      ));
    }
    return apps;
  }

  /// The apps open to agents on each phone `adb` can reach. Their socket names
  /// are read from the kernel's list, and each request goes through a port that
  /// `adb forward` opens just for it.
  static Future<List<_App>> _phoneApps() async {
    final String devices;
    try {
      devices = '${(await Process.run('adb', ['devices'])).stdout}';
    } on ProcessException {
      // No adb: no phones.
      return const [];
    }
    final apps = <_App>[];
    for (final line in const LineSplitter().convert(devices).skip(1)) {
      final [serial, state, ...] = line.split('\t') + ['', ''];
      if (state != 'device') continue;
      final sockets = '${(await Process.run('adb', ['-s', serial, 'shell', 'cat', '/proc/net/unix'])).stdout}';
      for (final name in {for (final m in RegExp(r'@klaku-agent\.(\S+)').allMatches(sockets)) m[1]!}) {
        apps.add((
          name: '$name@$serial',
          connect: () async {
            final forward = await Process.run('adb', [
              '-s',
              serial,
              'forward',
              'tcp:0',
              'localabstract:klaku-agent.$name',
            ]);
            final port = int.tryParse('${forward.stdout}'.trim());
            if (port == null) throw AgentFailure('adb could not reach $name on $serial: ${'${forward.stderr}'.trim()}');
            final socket = await Socket.connect(InternetAddress.loopbackIPv4, port);
            return (
              socket,
              () async => Process.run('adb', ['-s', serial, 'forward', '--remove', 'tcp:$port']).then((_) {}),
            );
          },
        ));
      }
    }
    return apps;
  }
}

/// An app open to agents and how to reach it: a function that connects to its
/// socket and returns a cleanup to run once the request is answered.
typedef _App = ({String name, Future<(Socket, Future<void> Function())> Function() connect});

/// A request an app couldn't fulfil, or no matching app.
class AgentFailure implements Exception {
  AgentFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

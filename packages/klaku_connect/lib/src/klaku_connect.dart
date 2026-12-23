import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A connection to Klaku Connect's service, for one app.
///
/// Answers come back in the order the service finishes them, matched to
/// their requests by id; events ([devices], [forgotten], [accept]) arrive
/// between them.
class KlakuConnect {
  KlakuConnect._(this.app, this._address, this._socket) {
    _socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_read, onDone: _closed, onError: (Object _) => _closed(), cancelOnError: true);
  }

  /// Which app this is, which scopes the protocols it listens for.
  final String app;

  final InternetAddress _address;
  final Socket _socket;
  int _nextId = 1;
  final _answers = <int, Completer<Object?>>{};
  final _devices = StreamController<List<Device>>.broadcast();
  final _forgotten = StreamController<Device>.broadcast();
  final _incoming = <String, StreamController<Link>>{};
  bool _watching = false;

  /// Connects as [app] to the service at [socket], or at its usual place:
  /// `$XDG_RUNTIME_DIR/klaku/connect` on the desktop, the abstract socket
  /// `klaku-connect` on Android. Returns null when no service answers.
  static Future<KlakuConnect?> connect({required String app, String? socket}) async {
    final address = socket != null ? InternetAddress(socket, type: InternetAddressType.unix) : defaultAddress();
    try {
      final connection = await Socket.connect(address, 0);
      connection.writeln(
        jsonEncode({
          'control': {'app': app},
        }),
      );
      return KlakuConnect._(app, address, connection);
    } on SocketException {
      return null;
    }
  }

  /// Where the service listens when nobody says otherwise.
  static InternetAddress defaultAddress() {
    if (Platform.isAndroid) return InternetAddress('@klaku-connect', type: InternetAddressType.unix);
    final runtime = Platform.environment['XDG_RUNTIME_DIR'] ?? Directory.systemTemp.path;
    return InternetAddress('$runtime/klaku/connect', type: InternetAddressType.unix);
  }

  /// Which device this is.
  Future<ThisDevice> device() async {
    final answer = await _call('device') as Map<String, Object?>;
    return ThisDevice(id: answer['id']! as String, name: answer['name']! as String);
  }

  /// Names this device, as the devices paired with it show it.
  Future<void> setName(String name) => _call('set_name', {'name': name});

  /// The devices paired with this one and whether each is online, at once
  /// and again whenever either changes.
  Stream<List<Device>> get devices {
    _watch();
    return _devices.stream;
  }

  /// Each paired device that forgets this one, as it was known, once this
  /// device has forgotten it too. It is already gone from [devices].
  Stream<Device> get forgotten {
    _watch();
    return _forgotten.stream;
  }

  void _watch() {
    if (_watching) return;
    _watching = true;
    _call('watch_devices');
  }

  /// Makes an invitation another device can pair with, good for [lifetime]
  /// (ten minutes unless said) and for one pairing.
  Future<String> invite({Duration? lifetime}) async {
    final answer = await _call('invite', {'seconds': ?lifetime?.inSeconds}) as Map<String, Object?>;
    return answer['ticket']! as String;
  }

  /// Pairs with the device that made [ticket].
  Future<void> pair(String ticket) => _call('pair', {'ticket': ticket});

  /// Forgets the paired device [device], by its id, which forgets this one
  /// in turn. Pairing with it again takes a new invitation.
  Future<void> forget(String device) => _call('forget', {'device': device});

  /// Pings the paired device [device], by its id.
  Future<Ping> ping(String device) async {
    final answer = await _call('ping', {'device': device}) as Map<String, Object?>;
    final milliseconds = (answer['round_trip_ms']! as num).toDouble();
    return Ping(
      roundTrip: Duration(microseconds: (milliseconds * 1000).round()),
      direct: answer['path'] == 'direct',
    );
  }

  /// Opens a stream to this app's [protocol] on the paired device [device].
  Future<Link> open(String device, String protocol) async {
    final socket = await Socket.connect(_address, 0);
    socket.writeln(
      jsonEncode({
        'open': {'app': app, 'device': device, 'protocol': protocol},
      }),
    );
    return Link._start(device, socket);
  }

  /// Streams paired devices open to this app's [protocol], until the
  /// subscription is cancelled. Listening again replaces this listener.
  Stream<Link> accept(String protocol) {
    late final StreamController<Link> links;
    links = StreamController<Link>(
      onListen: () {
        _incoming[protocol] = links;
        _call('listen', {'protocol': protocol}).catchError((Object error) {
          links.addError(error);
          return null;
        });
      },
      onCancel: () {
        if (_incoming[protocol] == links) _incoming.remove(protocol);
      },
    );
    return links.stream;
  }

  /// Closes the connection, which ends what it started: watching the
  /// devices, and listening.
  Future<void> close() async {
    await _socket.close();
    _socket.destroy();
  }

  Future<Object?> _call(String call, [Map<String, Object?> arguments = const {}]) {
    final id = _nextId++;
    final answer = Completer<Object?>();
    _answers[id] = answer;
    _socket.writeln(jsonEncode({'id': id, 'call': call, ...arguments}));
    return answer.future;
  }

  void _read(String line) {
    final message = jsonDecode(line) as Map<String, Object?>;
    switch (message) {
      case {'id': final int id}:
        final answer = _answers.remove(id);
        if (message['error'] case final String error) {
          answer?.completeError(KlakuConnectException(error));
        } else {
          answer?.complete(message['ok']);
        }
      case {'event': 'devices', 'devices': final List<Object?> listed}:
        _devices.add([for (final device in listed.cast<Map<String, Object?>>()) Device._from(device)]);
      case {'event': 'forgotten', 'device': final Map<String, Object?> device}:
        _forgotten.add(Device._from(device));
      case {
        'event': 'incoming',
        'protocol': final String protocol,
        'device': final String device,
        'stream': final String stream,
      }:
        final links = _incoming[protocol];
        if (links == null) return;
        _claim(device, stream).then(links.add, onError: links.addError);
    }
  }

  Future<Link> _claim(String device, String stream) async {
    final socket = await Socket.connect(_address, 0);
    socket.writeln(
      jsonEncode({
        'claim': {'stream': stream},
      }),
    );
    return Link._start(device, socket);
  }

  void _closed() {
    for (final answer in _answers.values) {
      answer.completeError(const KlakuConnectException('the service closed the connection'));
    }
    _answers.clear();
    _devices.close();
    _forgotten.close();
    for (final links in _incoming.values) {
      links.close();
    }
    _incoming.clear();
  }
}

/// This device, as the devices paired with it know it.
class ThisDevice {
  const ThisDevice({required this.id, required this.name});

  /// Its public key, in hex.
  final String id;
  final String name;
}

/// A device paired with this one.
class Device {
  const Device({required this.id, required this.name, required this.online});

  factory Device._from(Map<String, Object?> json) =>
      Device(id: json['id']! as String, name: json['name']! as String, online: json['online'] == true);

  /// Its public key, in hex.
  final String id;

  /// What it calls itself, as it said when it last paired.
  final String name;

  /// Whether a connection to it is open right now.
  final bool online;

  @override
  String toString() => 'Device($name, ${online ? 'online' : 'offline'})';
}

/// How a ping went.
class Ping {
  const Ping({required this.roundTrip, required this.direct});

  final Duration roundTrip;

  /// Whether it went straight between the devices rather than through a
  /// relay.
  final bool direct;
}

/// A stream to an app on a paired device: bytes each way, in order.
class Link {
  Link._(this.device, this._socket, this.input);

  /// Reads the service's one-line answer, then hands over the rest of the
  /// connection as the stream.
  static Future<Link> _start(String device, Socket socket) async {
    final bytes = StreamIterator(socket);
    final line = <int>[];
    final rest = <int>[];
    while (await bytes.moveNext()) {
      final chunk = bytes.current;
      final end = chunk.indexOf(10);
      if (end < 0) {
        line.addAll(chunk);
        continue;
      }
      line.addAll(chunk.sublist(0, end));
      rest.addAll(chunk.sublist(end + 1));
      break;
    }
    final answer = line.isEmpty ? null : jsonDecode(utf8.decode(line)) as Map<String, Object?>;
    if (answer == null || answer['ok'] != true) {
      socket.destroy();
      throw KlakuConnectException(answer?['error'] as String? ?? 'the service closed the connection');
    }
    final input = StreamController<List<int>>();
    input.onListen = () async {
      if (rest.isNotEmpty) input.add(rest);
      while (await bytes.moveNext()) {
        input.add(bytes.current);
      }
      await input.close();
    };
    return Link._(device, socket, input.stream);
  }

  /// The paired device at the other end, by its id.
  final String device;

  final Socket _socket;

  /// What the other app sends, until it finishes.
  final Stream<List<int>> input;

  /// Sends [bytes] to the other app.
  void add(List<int> bytes) => _socket.add(bytes);

  /// Says nothing more will be sent; [input] goes on until the other app
  /// finishes too.
  Future<void> finish() async {
    await _socket.flush();
    await _socket.close();
  }

  /// Drops the stream both ways at once.
  void destroy() => _socket.destroy();
}

/// A call the service refused, with its reason.
class KlakuConnectException implements Exception {
  const KlakuConnectException(this.message);

  final String message;

  @override
  String toString() => 'KlakuConnectException: $message';
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'app_dirs.dart';
import 'note_files.dart';

/// Ensures one app instance per notes folder. The first launch listens on a
/// socket; later launches forward their requests to it and exit, instead of
/// starting a second instance whose writes would race the first's over the same
/// files.
class SingleInstance {
  SingleInstance._(this._server, this._socket) {
    _server?.listen((client) {
      client
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(_requests.add, onError: (Object _) {}, cancelOnError: true);
    });
  }

  /// Null if no socket could be bound, in which case this launch runs on its
  /// own.
  final ServerSocket? _server;
  final File _socket;
  final _requests = StreamController<String>.broadcast();

  /// Requests from later launches, one line each.
  Stream<String> get requests => _requests.stream;

  /// Claims the single instance for [notesDir]. Returns null if another
  /// instance already holds it, after forwarding [requests] to it, one line
  /// each.
  static Future<SingleInstance?> claim(
    Directory notesDir, {
    required List<String> requests,
    Directory? socketDir,
  }) async {
    final socket = socketFor(notesDir, socketDir: socketDir);
    await socket.parent.create(recursive: true);
    final address = InternetAddress(socket.path, type: InternetAddressType.unix);
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return SingleInstance._(await ServerSocket.bind(address, 0), socket);
      } on SocketException {
        // Taken: by a running instance, or by one that crashed and left its
        // socket behind.
      }
      try {
        final other = await Socket.connect(address, 0, timeout: const Duration(seconds: 2));
        for (final request in requests) {
          other.write('$request\n');
        }
        await other.flush();
        await other.close();
        return null;
      } on SocketException {
        // Nobody is listening, so the socket is a leftover.
        try {
          socket.deleteSync();
        } on FileSystemException {
          break;
        }
      }
    }
    stderr.writeln('klaku-notes: could not listen on ${socket.path}; running without a single instance');
    return SingleInstance._(null, socket);
  }

  /// The socket for [notesDir], in [AppDirs.runtime] (or [socketDir]), named
  /// after the folder so each folder can have its own instance.
  static File socketFor(Directory notesDir, {Directory? socketDir}) =>
      File('${(socketDir ?? AppDirs.runtime).path}/notes-${folderKey(notesDir.absolute.path)}.sock');

  /// Stops listening and removes the socket, so the next launch becomes the
  /// instance.
  Future<void> close() async {
    final server = _server;
    if (server == null) return;
    await server.close();
    await _requests.close();
    try {
      await _socket.delete();
    } on FileSystemException {
      // Already gone.
    }
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'note_files.dart';

/// One app per notes folder. The first launch listens on a socket; a later
/// one hands its requests to it and ends, rather than opening a second app
/// whose writes would race the first's over the same files.
class SingleInstance {
  SingleInstance._(this._server, this._socket) {
    _server?.listen((client) {
      client.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter()).listen(
            _requests.add,
            onError: (Object _) {},
            cancelOnError: true,
          );
    });
  }

  /// Null where no socket could be had: then this launch runs alone.
  final ServerSocket? _server;
  final File _socket;
  final _requests = StreamController<String>.broadcast();

  /// What later launches asked for, one line each.
  Stream<String> get requests => _requests.stream;

  /// This launch as the one instance for [notesDir], or null when another
  /// already is, in which case [requests] have been handed to it, a line each.
  static Future<SingleInstance?> claim(
    Directory notesDir, {
    required List<String> requests,
    Directory? socketDir,
  }) async {
    final socket = socketFor(notesDir, socketDir: socketDir);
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

  /// The socket for [notesDir]: in the user's runtime directory, named for
  /// the folder, so two folders can each have their app.
  static File socketFor(Directory notesDir, {Directory? socketDir}) {
    final dir = socketDir ?? Directory(Platform.environment['XDG_RUNTIME_DIR'] ?? Directory.systemTemp.path);
    return File('${dir.path}/klaku-notes-${folderKey(notesDir)}.sock');
  }

  /// Stops listening and takes the socket away, so the next launch is first.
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

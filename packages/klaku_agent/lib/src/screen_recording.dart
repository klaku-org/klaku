import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';

import 'agent_client.dart';

/// The desktop recorded into a clip, for the user to watch: through GNOME
/// Shell's screencast, the one a program may ask for on GNOME under
/// Wayland, where no program may read the screen itself. Plain Dart, for
/// the `klaku` command.
///
/// GNOME ends a screencast when whoever asked for it leaves the bus, so
/// this stays on it, for [during] or until [stop] completes, whichever is
/// first. A frame is written only when the screen changes.
abstract final class ScreenRecording {
  /// Records the whole screen, or [area] of it (in the screen's logical
  /// pixels), into [file], a WebM, and returns where GNOME wrote it.
  static Future<String> record(String file, {required Duration during, Future<void>? stop, ({int x, int y, int width, int height})? area}) async {
    final bus = DBusClient.session();
    final cast = DBusRemoteObject(bus, name: 'org.gnome.Shell.Screencast', path: DBusObjectPath('/org/gnome/Shell/Screencast'));
    const interface = 'org.gnome.Shell.Screencast';
    final options = DBusDict.stringVariant({'framerate': const DBusInt32(30)});
    try {
      final started = await cast.callMethod(
        interface,
        area == null ? 'Screencast' : 'ScreencastArea',
        [
          if (area case (:final x, :final y, :final width, :final height)) ...[DBusInt32(x), DBusInt32(y), DBusInt32(width), DBusInt32(height)],
          DBusString(File(file).absolute.path),
          options,
        ],
        replySignature: DBusSignature('bs'),
      );
      final [ok, written] = started.values;
      if (!ok.asBoolean()) throw AgentFailure('GNOME would not record the screen (one recording at a time)');
      final done = Completer<void>();
      // A timer, not a delay: one left running would keep the command
      // alive after a stop, to the end of [during].
      final timer = Timer(during, done.complete);
      stop?.then((_) => done.isCompleted ? null : done.complete());
      await done.future;
      timer.cancel();
      await cast.callMethod(interface, 'StopScreencast', [], replySignature: DBusSignature('b'));
      return written.asString();
    } on DBusServiceUnknownException {
      throw AgentFailure("no GNOME Shell screencast on this desktop; record with the compositor's own recorder");
    } on DBusMethodResponseException catch (e) {
      throw AgentFailure('GNOME would not record the screen: ${e.errorName}');
    } finally {
      await bus.close();
    }
  }
}

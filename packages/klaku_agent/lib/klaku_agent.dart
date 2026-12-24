/// Opens a Klaku app to AI agents: its semantics tree (what a screen reader
/// reads) can be read and acted on over a socket, which the `klaku agent` command
/// (`bin/klaku.dart`) talks to.
///
/// Runs on any platform; it only listens on the desktop and on phones, and only
/// when enabled.
library;

import 'src/agent_none.dart' if (dart.library.io) 'src/agent_io.dart' as platform;

export 'src/commands.dart';
export 'src/screenshots.dart';
export 'src/semantics_tree.dart';

abstract final class KlakuAgent {
  /// Opens [app] to agents if the user enabled it: `KLAKU_AGENT=1` on the
  /// desktop, or the `debug.klaku.agent` property (set over adb) on a phone.
  /// The contents of an app's windows belong to the user, so only they can turn
  /// this on.
  ///
  /// [app] names the socket, e.g. `calculator`, and is the name `klaku agent` uses
  /// for the app. `KlakuApp` calls this with its `id`, so apps don't need to.
  /// Calling it again does nothing.
  static Future<void> listen(String app) => platform.listen(app);
}

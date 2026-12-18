/// A Klaku app open to agents: its semantics tree, what a screen reader
/// reads, for an agent to read and act on, over a socket that the `klaku`
/// command (`bin/klaku.dart`) speaks to.
///
/// Runs anywhere; listens on the desktop and on a phone, only when asked to.
library;

import 'src/agent_none.dart' if (dart.library.io) 'src/agent_io.dart' as platform;

export 'src/screenshots.dart';
export 'src/semantics_tree.dart';

abstract final class KlakuAgent {
  /// Opens [app] to agents, when `KLAKU_AGENT=1` is set (on a phone, the
  /// property `debug.klaku.agent`, set over adb): what is in its
  /// windows is the user's, so it is theirs to open. [app] names the
  /// socket, `calculator`, and what `klaku` calls it. `KlakuApp` calls it
  /// with its `id`, so an app does not; a second call does nothing.
  static Future<void> listen(String app) => platform.listen(app);
}

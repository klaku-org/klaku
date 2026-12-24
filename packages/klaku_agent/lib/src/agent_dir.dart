import 'dart:io';

/// The directory where apps open to agents put their sockets, one per app
/// process, named like `calculator.4242.sock`. It's in the user's runtime
/// directory, which only they can access, or in a per-user folder under the
/// temp directory if there is none. Plain Dart, so the `klaku agent` command can use
/// it too.
Directory agentDir() {
  final env = Platform.environment;
  final runtime = switch (env['XDG_RUNTIME_DIR']) {
    final dir? => '$dir/klaku',
    null => '${Directory.systemTemp.path}/klaku-${env['USER'] ?? 'user'}',
  };
  return Directory('$runtime/agent');
}

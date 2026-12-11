import 'dart:io';

/// Where apps open to agents listen, a socket each named for the app and
/// its process, `calculator.4242.sock`: in the user's runtime directory,
/// which only they can reach, or a folder of their own in the temporary
/// one where there is none. Plain Dart, for the `klaku` command too.
Directory agentDir() {
  final env = Platform.environment;
  final runtime = switch (env['XDG_RUNTIME_DIR']) {
    final dir? => '$dir/klaku',
    null => '${Directory.systemTemp.path}/klaku-${env['USER'] ?? 'user'}',
  };
  return Directory('$runtime/agent');
}

import 'package:file/file.dart';

import 'app_source.dart';
import 'desktop_file.dart';
import 'opener.dart';

/// The phone's opener: a `.desktop` file's app is launched by its
/// `X-Klaku-Android=` key through [apps], and any other file is handed to
/// [files], which opens it in the app Android chooses.
class AndroidOpener implements Opener {
  AndroidOpener({required this.fs, required this.files, required this.apps});

  final FileSystem fs;
  final Opener files;
  final AppSource apps;

  @override
  Future<void> open(String path) async {
    if (!path.endsWith('.desktop')) return files.open(path);
    final android = DesktopFile.parse(await fs.file(path).readAsString())?.android;
    if (android == null) throw const OpenFailure('It names no app on a phone.');
    await apps.launch(android);
  }
}

import 'src/web_apps.dart';
import 'src/web_desktop.dart';

/// The desktop in a web page with Notes, its sample notes a window each, and
/// Files open on the folder they are in, where they are found: Notes' demo
/// on its page of klaku.org.
Future<void> main() => runWebDesktop((windows) async {
  final files = await openFilesAndNotes(windows);
  await files.start();
  await files.go('${files.environment.home}/Notes');
});

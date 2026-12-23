// The calls klaku_app's Dart makes into its Android plugin. Generates
// `lib/src/klaku_host.g.dart` and the plugin's `KlakuHost.g.kt`; run
// `dart run pigeon --input pigeons/klaku_host.dart` from this package after
// changing it.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/klaku_host.g.dart',
    kotlinOut: 'android/src/main/kotlin/org/klaku/app/KlakuHost.g.kt',
    kotlinOptions: KotlinOptions(package: 'org.klaku.app'),
    dartPackageName: 'klaku_app',
  ),
)
/// The folders Android gives the app.
class HostFolders {
  HostFolders({required this.files, required this.cache});

  /// The app's private files folder, `Context.filesDir`.
  String files;

  /// The app's cache folder, `Context.cacheDir`.
  String cache;
}

@HostApi()
abstract class KlakuHostApi {
  HostFolders folders();

  /// The system palette's accent at its middle tone, as an ARGB int, or null
  /// before Android 12, which has no palette.
  int? accent();
}

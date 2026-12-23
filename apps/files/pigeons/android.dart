// The calls between Files' Dart and its Android activities: shared storage
// and opening files (`MainActivity`), the apps there are to start, the
// wallpaper (`HomeActivity`), and what the activities tell Dart. Generates
// `lib/src/data/services/android.g.dart` and `Android.g.kt`; run
// `dart run pigeon --input pigeons/android.dart` from this app after changing
// it (the pre-commit hook checks they are current).
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/data/services/android.g.dart',
    kotlinOut: 'android/app/src/main/kotlin/org/klaku/files/Android.g.kt',
    kotlinOptions: KotlinOptions(package: 'org.klaku.files'),
    dartPackageName: 'klaku_files',
  ),
)
/// Where Files' folders are.
class StorageDirs {
  StorageDirs({required this.app, required this.shared});

  /// The app's private files.
  String app;

  /// Shared storage, what file managers call internal storage.
  String shared;
}

/// An app there is to start.
class AndroidApp {
  AndroidApp({required this.id, required this.label, required this.icon, required this.themed, this.colour});

  /// What starts it: its launcher activity's component, flattened.
  String id;
  String label;

  /// Its icon as a PNG: the one-colour layer where it has one.
  Uint8List icon;

  /// Whether [icon] is the one-colour layer, to tint.
  bool themed;

  /// Its icon in colour, small, for its tile's colour, where [icon] is the
  /// one-colour layer.
  Uint8List? colour;
}

/// Shared storage, and the apps files open in.
@HostApi()
abstract class StorageApi {
  StorageDirs dirs();

  bool hasAllFilesAccess();

  /// Asks for all-files access: from Android 11 a page in Settings, whose
  /// answer is read on resuming; before it, a dialog, answered when this
  /// returns.
  @async
  void askAllFilesAccess();

  /// Hands the file at [path] to the app made for it, or a folder to the file
  /// manager; fails where no app opens it.
  void open(String path);

  /// The folder the file manager was asked to open at, if it was.
  String? folder();
}

/// The apps there are to start.
@HostApi()
abstract class AppsApi {
  @async
  List<AndroidApp> apps();

  /// Starts the app [id] names, answering false where it is not installed.
  bool launch(String id);

  /// Each time an app is installed, removed or updated, while Dart listens.
  Stream<bool> appsChanges();
}

/// The wallpaper, for home.
@HostApi()
abstract class WallpaperApi {
  /// The wallpaper as a JPEG as large as covers the screen, or null where
  /// Android does not give it.
  @async
  Uint8List? read();

  /// Each time the wallpaper changes, while Dart listens.
  Stream<bool> wallpaperChanges();
}

/// What the activities tell Dart.
@FlutterApi()
abstract class ActivityApi {
  /// Home was pressed with home already showing.
  void homePressed();

  /// A folder was asked for with the file manager already running.
  void openFolder(String path);
}

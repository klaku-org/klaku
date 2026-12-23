// The calls the app's Dart makes into its Android activity. Generates
// `lib/src/data/services/service.g.dart` and the activity's `Service.g.kt`;
// run `dart run pigeon --input pigeons/service.dart` from this app after
// changing it (the pre-commit hook checks they are current).
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/data/services/service.g.dart',
    kotlinOut: 'android/app/src/main/kotlin/org/klaku/connect/Service.g.kt',
    kotlinOptions: KotlinOptions(package: 'org.klaku.connect'),
    dartPackageName: 'klaku_connect_app',
  ),
)
/// Klaku Connect's service on the phone, which the app runs.
@HostApi()
abstract class ServiceApi {
  /// Starts the service in its foreground service, if it is not running,
  /// asking first to show its notification.
  void start();
}

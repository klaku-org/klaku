import 'platform.dart';

/// What an app can need beyond what every app gets from its platform (its
/// file system and folders, the system's appearance, Klaku's settings and its
/// window).
///
/// An app declares what it uses in its spec (`KlakuAppSpec.uses`), and its
/// environment asks [KlakuPlatform.uses] before using one. A platform made for
/// the spec refuses a capability the spec does not declare, so an app's spec
/// test catches an undeclared use. Nothing stops a process at run time: the
/// declaration is checked by tests, not by the system.
///
/// {@category Platform}
enum Capability {
  /// Shared storage, what file managers call internal storage, with
  /// all-files access.
  sharedStorage(
    on: {PlatformKind.android},
    androidPermissions: {
      'android.permission.MANAGE_EXTERNAL_STORAGE',
      'android.permission.WRITE_EXTERNAL_STORAGE',
      'android.permission.READ_EXTERNAL_STORAGE',
    },
  ),

  /// The installed apps, to list and start.
  installedApps(on: {PlatformKind.android}),

  /// The system's wallpaper.
  wallpaper(on: {PlatformKind.android}),

  /// A camera, to read codes with. Its Android permission comes from the
  /// plugin that reads them.
  camera(on: {PlatformKind.android}),

  /// Klaku Connect's service: reached on the desktop, run by the app on a
  /// phone.
  connect(
    on: {PlatformKind.linux, PlatformKind.android},
    androidPermissions: {
      'android.permission.INTERNET',
      'android.permission.ACCESS_NETWORK_STATE',
      'android.permission.CHANGE_NETWORK_STATE',
      'android.permission.FOREGROUND_SERVICE',
      'android.permission.FOREGROUND_SERVICE_CONNECTED_DEVICE',
      'android.permission.POST_NOTIFICATIONS',
      'android.permission.RECEIVE_BOOT_COMPLETED',
    },
  ),

  /// Being the system's keyboard, typing into other apps' fields.
  textInput(on: {PlatformKind.android}),

  /// Other programs' windows, from the compositor the app runs in.
  windows(on: {PlatformKind.linux});

  const Capability({required this.on, this.androidPermissions = const {}});

  /// The platforms that have it.
  final Set<PlatformKind> on;

  /// What an Android app's own manifest must ask for to use it.
  final Set<String> androidPermissions;
}

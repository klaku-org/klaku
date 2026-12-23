import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter/foundation.dart';
import 'package:klaku_window/klaku_window.dart';

import 'appearance.dart';
import 'capability.dart';
import 'json_file.dart';
import 'platform_none.dart' if (dart.library.io) 'platform_io.dart' as impl;
import 'prefs.dart';
import 'settings.dart';

/// The platforms a Klaku app runs on.
///
/// {@category Platform}
enum PlatformKind { linux, android, web, macos, windows }

/// The folders an app keeps its files in.
///
/// {@category Platform}
@immutable
class AppFolders {
  /// The folders of the app [id] under [configRoot].
  AppFolders(this.configRoot, String id) : config = configRoot.childDirectory('klaku').childDirectory(id);

  /// The folder every Klaku app shares, where `klaku/settings.json` lives:
  /// `$XDG_CONFIG_HOME` on Linux, `config` in the app's private files on
  /// Android.
  final Directory configRoot;

  /// The app's own settings: `klaku/<id>` under [configRoot].
  final Directory config;
}

/// What every Klaku app is given by the platform it runs on: the file system
/// and its folders there, the system's appearance, Klaku's own settings and
/// the window. An app's environment takes it and adds the services only that
/// app needs.
///
/// [current] chooses the platform once, in `main`. A test or a web demo uses
/// [KlakuPlatform.memory], which keeps everything in memory.
///
/// {@category Platform}
abstract interface class KlakuPlatform {
  /// The platform this process runs on, for the app [id], which declares it
  /// [uses] what it needs (see [KlakuPlatform.uses]). A memory platform on the
  /// web, under `flutter test`, and on macOS and Windows until their folders
  /// are decided.
  static Future<KlakuPlatform> current(String id, {Set<Capability>? uses}) => impl.currentPlatform(id, uses);

  /// Everything in memory, standing in for [kind]: a fresh in-memory file
  /// system unless [fs] is given, no system appearance unless [appearance]
  /// is, and Klaku's settings in that file system. Given [uses], it refuses
  /// any capability not in it.
  factory KlakuPlatform.memory(
    String id, {
    PlatformKind kind = PlatformKind.linux,
    FileSystem? fs,
    AppearanceSource? appearance,
    AppWindow window = const FramedWindow(),
    Set<Capability>? uses,
  }) {
    final files = fs ?? MemoryFileSystem();
    final folders = AppFolders(files.directory('/config'), id);
    return PlatformServices(
      id: id,
      kind: kind,
      fs: files,
      folders: folders,
      appearance: appearance ?? const NoAppearance(),
      settings: klakuSettings(folders),
      window: window,
      declared: uses,
    );
  }

  /// The app's Klaku name, such as `files`.
  String get id;

  PlatformKind get kind;

  FileSystem get fs;

  AppFolders get folders;

  /// The system's accent and contrast.
  AppearanceSource get appearance;

  /// Klaku's own settings, shared by every Klaku app, keyed by [KlakuPrefs].
  Prefs get settings;

  /// The window the app runs in, or a [FramedWindow] where there is none to
  /// move or close (a phone, the web).
  AppWindow get window;

  /// Whether [capability] is there to use on this platform. Throws a
  /// [StateError] if the app did not declare it, so its spec test fails.
  bool uses(Capability capability);

  /// The same platform for another app hosted in this process, as the web
  /// desktop hosts Files: the app [id]'s own folders, in [window] if given,
  /// with this platform's file system, appearance and settings.
  KlakuPlatform forApp(String id, {AppWindow? window, Set<Capability>? uses});
}

/// Klaku's settings in [folders]' shared config folder, read and followed.
///
/// {@category Platform}
Prefs klakuSettings(AppFolders folders) =>
    Prefs(JsonFile(folders.configRoot.childDirectory('klaku').childFile('settings.json')), KlakuPrefs.all)..load();

/// A [KlakuPlatform] made from its parts, which [KlakuPlatform.current] and
/// [KlakuPlatform.memory] put together.
///
/// {@category Platform}
class PlatformServices implements KlakuPlatform {
  const PlatformServices({
    required this.id,
    required this.kind,
    required this.fs,
    required this.folders,
    required this.appearance,
    required this.settings,
    required this.window,
    this.declared,
  });

  @override
  final String id;
  @override
  final PlatformKind kind;
  @override
  final FileSystem fs;
  @override
  final AppFolders folders;
  @override
  final AppearanceSource appearance;
  @override
  final Prefs settings;
  @override
  final AppWindow window;

  /// What the app declared it uses, or null where nothing is checked.
  final Set<Capability>? declared;

  @override
  bool uses(Capability capability) {
    if (declared case final declared? when !declared.contains(capability)) {
      throw StateError('$id uses ${capability.name}, which its spec does not declare');
    }
    return capability.on.contains(kind);
  }

  @override
  KlakuPlatform forApp(String id, {AppWindow? window, Set<Capability>? uses}) => PlatformServices(
    id: id,
    kind: kind,
    fs: fs,
    folders: AppFolders(folders.configRoot, id),
    appearance: appearance,
    settings: settings,
    window: window ?? this.window,
    declared: uses,
  );
}

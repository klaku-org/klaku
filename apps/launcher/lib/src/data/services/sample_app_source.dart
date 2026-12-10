import 'dart:async';

import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/app.dart';
import 'app_source.dart';

/// Apps to show where there is no phone to ask: on the desktop, while
/// working on the launcher, and in tests. Opening one only records it.
class SampleAppSource implements AppSource {
  SampleAppSource();

  /// What has been opened, in order.
  final opened = <LaunchableApp>[];

  static const _apps = [
    ('Browser', KIcons.globe),
    ('Calculator', KIcons.calculator),
    ('Calendar', KIcons.calendar),
    ('Camera', KIcons.camera),
    ('Clock', KIcons.clock),
    ('Files', KIcons.folder),
    ('Mail', KIcons.mail),
    ('Maps', KIcons.map),
    ('Messages', KIcons.messageSquare),
    ('Music', KIcons.music),
    ('Notes', KIcons.stickyNote),
    ('Phone', KIcons.phone),
    ('Photos', KIcons.image),
    ('Podcasts', KIcons.podcast),
    ('Settings', KIcons.settings2),
    ('Terminal', KIcons.squareTerminal),
    ('Weather', KIcons.cloudSun),
  ];

  @override
  Future<List<LaunchableApp>> apps() async => [
        for (final (label, glyph) in _apps) LaunchableApp(id: 'sample/${label.toLowerCase()}', label: label, icon: GlyphIcon(glyph)),
        ..._extra,
      ];

  /// Apps that come and go: [changes] tells of each change made here.
  final _changes = StreamController<void>.broadcast();

  /// Adds [app], as if installed.
  void install(LaunchableApp app) {
    _extra.add(app);
    _changes.add(null);
  }

  /// Takes [app] away again, as while it is updated.
  void uninstall(LaunchableApp app) {
    _extra.remove(app);
    _changes.add(null);
  }

  final _extra = <LaunchableApp>[];

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<void> launch(LaunchableApp app) async => opened.add(app);

  @override
  void firstFrameDrawn() {}
}

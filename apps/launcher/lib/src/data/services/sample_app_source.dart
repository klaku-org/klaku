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
      ];

  @override
  Future<void> launch(LaunchableApp app) async => opened.add(app);

  @override
  void firstFrameDrawn() {}
}

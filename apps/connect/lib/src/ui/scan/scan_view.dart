import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/camera.dart';
import '../strings.dart';

/// Scanning another device's invitation, drawn from plain values: the
/// camera's preview in a square, or why the camera cannot be used.
class ScanView extends StatelessWidget {
  const ScanView({
    required this.camera,
    this.error,
    this.onBack,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  /// The camera's preview, which the page makes from the platform's scanner.
  final Widget camera;

  /// Why the camera cannot be used, shown in its place.
  final CameraProblem? error;

  final VoidCallback? onBack;

  /// What a frameless window needs from the screen instead of a frame.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final grid = KLayoutGrid.of(context);
    final muted = theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted);
    final strings = stringsOf(context);
    return ResizeFrame(
      enabled: onBeginResize != null,
      onResize: onBeginResize ?? (_) {},
      child: KPage(
        child: AppScreen(
          title: strings.scan,
          onBack: onBack,
          onClose: onClose,
          onDragStart: onBeginMove,
          body: (context, heading) => ListView(
            padding: EdgeInsets.only(bottom: KSpace.s32),
            children: [
              ?heading,
              Padding(
                padding: EdgeInsets.symmetric(horizontal: grid.margin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(strings.pointCamera, style: muted),
                    SizedBox(height: KSpace.s16),
                    if (error case final error?)
                      KMessage(message: strings.cameraProblem(error.name), semanticIdentifier: 'scan.error')
                    else
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Semantics(
                              label: strings.camera,
                              identifier: 'camera',
                              child: ClipRect(child: camera),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

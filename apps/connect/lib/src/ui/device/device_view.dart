import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../devices/devices_state.dart';
import '../strings.dart';

/// One paired device, drawn from plain values: whether it is online, how
/// its last ping went, and forgetting it.
class DeviceView extends StatelessWidget {
  const DeviceView({
    required this.device,
    this.onBack,
    this.onPing,
    this.onForget,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  final DeviceRow device;
  final VoidCallback? onBack;

  /// Pings the device; the button shows it is busy until a returned future
  /// ends.
  final KPressCallback? onPing;

  /// Forgets the device, once the person has confirmed it.
  final VoidCallback? onForget;

  /// What a frameless window needs from the screen instead of a frame.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final grid = KLayoutGrid.of(context);
    final strings = stringsOf(context);
    return ResizeFrame(
      enabled: onBeginResize != null,
      onResize: onBeginResize ?? (_) {},
      child: KPage(
        child: AppScreen(
          title: device.name,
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
                    Semantics(
                      identifier: 'device.status',
                      child: Text(
                        deviceStatus(strings, online: device.online, ping: device.ping),
                        style: theme.typography.body,
                      ),
                    ),
                    SizedBox(height: KSpace.s16),
                    if (onPing case final onPing?)
                      KButton(label: strings.ping, semanticIdentifier: 'ping', onPressed: onPing),
                    if (onForget case final onForget?) ...[
                      SizedBox(height: KSpace.s32),
                      KButton(
                        label: strings.forget,
                        variant: KButtonVariant.danger,
                        semanticIdentifier: 'forget',
                        onPressed: onForget,
                      ),
                    ],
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

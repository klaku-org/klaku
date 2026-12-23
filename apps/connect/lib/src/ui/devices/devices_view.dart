import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'devices_state.dart';

/// The app's first screen, drawn from plain values: this device's name, the
/// devices paired with it and which are online, each opening its own page,
/// and pairing another.
class DevicesView extends StatelessWidget {
  const DevicesView({
    required this.state,
    this.onPair,
    this.onOpen,
    this.onRetry,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  final DevicesState state;

  /// Opens pairing with another device.
  final VoidCallback? onPair;

  /// Opens a paired device's page, by its id.
  final ValueChanged<String>? onOpen;

  /// Tries reaching the service again.
  final VoidCallback? onRetry;

  /// What a frameless window needs from the screen instead of a frame.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final grid = KLayoutGrid.of(context);
    final ready = state.status == ConnectStatus.ready;
    return ResizeFrame(
      enabled: onBeginResize != null,
      onResize: onBeginResize ?? (_) {},
      child: KPage(
        child: AppScreen(
          title: 'devices',
          onClose: onClose,
          onDragStart: onBeginMove,
          // Shown in every state, so the header keeps its place; it pairs only
          // once the service answers.
          primary: KIconButton(
            icon: KIcons.plus,
            tooltip: 'Pair a device',
            primary: true,
            semanticIdentifier: 'pair',
            disabledReason: ready ? null : 'Klaku Connect is not running',
            onPressed: ready ? onPair : null,
          ),
          body: (context, heading) => switch (state.status) {
            ConnectStatus.connecting => Column(
              children: [
                ?heading,
                const Expanded(
                  child: Center(child: KProgress(label: 'Reaching the service')),
                ),
              ],
            ),
            ConnectStatus.notRunning => ListView(
              children: [
                ?heading,
                KEmpty(
                  title: 'not running',
                  message: state.notRunning,
                  action: onRetry == null
                      ? null
                      : KButton(label: 'Try again', semanticIdentifier: 'retry', onPressed: onRetry),
                ),
              ],
            ),
            ConnectStatus.ready => ListView(
              children: [
                ?heading,
                Padding(
                  padding: EdgeInsets.fromLTRB(grid.margin, 0, grid.margin, KSpace.s16),
                  child: Text(
                    'This device is ${state.name ?? 'unnamed'}',
                    style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted),
                  ),
                ),
                if (state.devices.isEmpty)
                  const KEmpty(
                    title: 'no devices yet',
                    message: 'Pair another device to reach it from every Klaku app.',
                  )
                else
                  KList.of(shrinkWrap: true, [
                    for (final device in state.devices)
                      KListRow(
                        title: Text(device.name),
                        subtitle: Text(_subtitle(device)),
                        // What an agent passes to a command that takes a
                        // device.
                        semanticIdentifier: 'device:${device.id}',
                        onPressed: onOpen == null ? null : () => onOpen!(device.id),
                      ),
                  ]),
              ],
            ),
          },
        ),
      ),
    );
  }

  static String _subtitle(DeviceRow device) => [device.online ? 'Online' : 'Offline', ?device.ping].join(' · ');
}

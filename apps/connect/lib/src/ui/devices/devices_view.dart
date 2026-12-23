import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../strings.dart';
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
    final strings = stringsOf(context);
    return ResizeFrame(
      enabled: onBeginResize != null,
      onResize: onBeginResize ?? (_) {},
      child: KPage(
        child: AppScreen(
          title: strings.devices,
          onClose: onClose,
          onDragStart: onBeginMove,
          // Shown in every state, so the header keeps its place; it pairs only
          // once the service answers.
          primary: KIconButton(
            icon: KIcons.plus,
            tooltip: strings.pairDevice,
            primary: true,
            semanticIdentifier: 'pair',
            disabledReason: ready ? null : strings.notRunningReason,
            onPressed: ready ? onPair : null,
          ),
          body: (context, heading) => switch (state.status) {
            ConnectStatus.connecting => Column(
              children: [
                ?heading,
                Expanded(
                  child: Center(child: KProgress(label: strings.reaching)),
                ),
              ],
            ),
            ConnectStatus.notRunning => ListView(
              children: [
                ?heading,
                KEmpty(
                  title: strings.notRunning,
                  message: strings.startService(state.service.name),
                  action: onRetry == null
                      ? null
                      : KButton(label: strings.tryAgain, semanticIdentifier: 'retry', onPressed: onRetry),
                ),
              ],
            ),
            ConnectStatus.ready => ListView(
              children: [
                ?heading,
                Padding(
                  padding: EdgeInsets.fromLTRB(grid.margin, 0, grid.margin, KSpace.s16),
                  child: Text(
                    strings.thisDevice(state.name ?? strings.unnamed),
                    style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted),
                  ),
                ),
                if (state.devices.isEmpty)
                  KEmpty(title: strings.noDevices, message: strings.noDevicesMessage)
                else
                  KList.of(shrinkWrap: true, [
                    for (final device in state.devices)
                      KListRow(
                        title: Text(device.name),
                        subtitle: Text(deviceStatus(strings, online: device.online, ping: device.ping)),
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
}

import 'package:flutter/widgets.dart';
import 'package:klaku_connect_app/views.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import 'frame.dart';

const _ticket = 'C72P2SCDMEF2AG7CACQIIT4ZAJOCDGSFTFS6OIQLM2V4JQGRSMYQ';

/// Klaku Connect: the paired devices, and pairing another.
final connect = WidgetbookFolder(
  name: 'Connect',
  children: [
    WidgetbookComponent(
      name: 'DevicesView',
      useCases: [
        WidgetbookUseCase(
          name: 'paired devices and one pinged',
          builder: (context) => framed(
            phone,
            const DevicesView(
              state: DevicesState(
                status: ConnectStatus.ready,
                name: 'Pixel',
                devices: [
                  DeviceRow(id: 'b0b0b0b0b0', name: 'laptop', online: true, ping: '4.5 ms, direct'),
                  DeviceRow(id: 'c0c0c0c0c0', name: 'desktop', online: false),
                ],
              ),
              onPair: ignore,
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'no devices yet',
          builder: (context) => framed(
            phone,
            const DevicesView(
              state: DevicesState(status: ConnectStatus.ready, name: 'Pixel'),
              onPair: ignore,
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'not running',
          builder: (context) => framed(
            phone,
            DevicesView(
              state: const DevicesState(
                status: ConnectStatus.notRunning,
                notRunning: 'Start it with klaku-connect serve, or its systemd unit.',
              ),
              onRetry: ignore,
            ),
          ),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'DeviceView',
      useCases: [
        WidgetbookUseCase(
          name: 'online and pinged',
          builder: (context) => framed(
            phone,
            const DeviceView(
              device: DeviceRow(id: 'b0b0b0b0b0', name: 'laptop', online: true, ping: '4.5 ms, direct'),
              onBack: ignore,
              onPing: ignore,
              onForget: ignore,
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'pinging',
          builder: (context) => framed(
            phone,
            const DeviceView(
              device: DeviceRow(id: 'b0b0b0b0b0', name: 'laptop', online: true, pinging: true),
              onBack: ignore,
              onPing: ignore,
              onForget: ignore,
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'offline',
          builder: (context) => framed(
            phone,
            const DeviceView(
              device: DeviceRow(id: 'c0c0c0c0c0', name: 'desktop', online: false, ping: 'No answer'),
              onBack: ignore,
              onPing: ignore,
              onForget: ignore,
            ),
          ),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'PairView',
      useCases: [
        WidgetbookUseCase(
          name: 'an invitation to show',
          builder: (context) => framed(
            phone,
            PairView(
              state: const PairState(ticket: _ticket),
              onBack: ignore,
              onPair: ignore,
              onScan: ignore,
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'a pairing that failed',
          builder: (context) => framed(
            phone,
            PairView(
              state: const PairState(ticket: _ticket, error: 'the other device refused to pair'),
              onBack: ignore,
            ),
          ),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'ScanView',
      useCases: [
        WidgetbookUseCase(
          name: 'the camera',
          builder: (context) => framed(
            phone,
            ScanView(
              camera: Builder(builder: (context) => ColoredBox(color: KlakuTheme.of(context).colors.inkFaint)),
              onBack: ignore,
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'a camera that cannot be used',
          builder: (context) => framed(
            phone,
            const ScanView(
              camera: SizedBox.shrink(),
              error: 'Klaku Connect may not use the camera. Allow it in the phone’s settings, or paste the invitation.',
              onBack: ignore,
            ),
          ),
        ),
      ],
    ),
  ],
);

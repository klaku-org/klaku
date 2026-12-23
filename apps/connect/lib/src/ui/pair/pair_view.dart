import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../strings.dart';
import 'pair_state.dart';

/// Pairing, drawn from plain values: this device's invitation as a QR code
/// and as text, and a field for another device's, or its code scanned.
class PairView extends StatefulWidget {
  const PairView({
    required this.state,
    this.onBack,
    this.onCopy,
    this.onPair,
    this.onScan,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  final PairState state;
  final VoidCallback? onBack;

  /// Copies this device's invitation.
  final ValueChanged<String>? onCopy;

  /// Pairs with the device whose invitation was pasted.
  final ValueChanged<String>? onPair;

  /// Opens the camera to read the other device's invitation from its code.
  final VoidCallback? onScan;

  /// What a frameless window needs from the screen instead of a frame.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  State<PairView> createState() => _PairViewState();
}

class _PairViewState extends State<PairView> {
  final _theirs = TextEditingController();

  @override
  void dispose() {
    _theirs.dispose();
    super.dispose();
  }

  void _pair() => widget.onPair?.call(_theirs.text);

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final grid = KLayoutGrid.of(context);
    final state = widget.state;
    final muted = theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted);
    final strings = stringsOf(context);
    return ResizeFrame(
      enabled: widget.onBeginResize != null,
      onResize: widget.onBeginResize ?? (_) {},
      child: KPage(
        child: AppScreen(
          title: strings.pair,
          onBack: widget.onBack,
          onClose: widget.onClose,
          onDragStart: widget.onBeginMove,
          body: (context, heading) => ListView(
            padding: EdgeInsets.only(bottom: KSpace.s32),
            children: [
              ?heading,
              Padding(
                padding: EdgeInsets.symmetric(horizontal: grid.margin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(strings.showThis, style: muted),
                    SizedBox(height: KSpace.s16),
                    if (state.ticket case final ticket?) ...[
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: KQrCode(data: ticket, semanticLabel: strings.invitation),
                        ),
                      ),
                      SizedBox(height: KSpace.s16),
                      Semantics(
                        identifier: 'ticket',
                        child: Text(ticket, style: theme.typography.mono.copyWith(color: theme.colors.inkMuted)),
                      ),
                      SizedBox(height: KSpace.s8),
                      if (widget.onCopy case final onCopy?)
                        KButton(
                          label: strings.copy,
                          icon: KIcons.copy,
                          semanticIdentifier: 'copy',
                          onPressed: () => onCopy(ticket),
                        ),
                    ] else
                      Center(child: KProgress(label: strings.makingInvitation)),
                    SizedBox(height: KSpace.s32),
                    KField(
                      label: strings.pairWithAnother,
                      help: widget.onScan == null ? strings.pasteInvitation : strings.pasteOrScan,
                      error: state.error,
                      child: KTextField(
                        controller: _theirs,
                        placeholder: strings.itsInvitation,
                        semanticIdentifier: 'theirs',
                        maxLines: 3,
                        minLines: 1,
                        onSubmitted: (_) => _pair(),
                      ),
                    ),
                    SizedBox(height: KSpace.s16),
                    Wrap(
                      spacing: KSpace.s8,
                      runSpacing: KSpace.s8,
                      children: [
                        KButton(
                          label: state.pairing ? strings.pairing : strings.pairButton,
                          variant: KButtonVariant.primary,
                          semanticIdentifier: 'pair.go',
                          onPressed: state.pairing || widget.onPair == null ? null : _pair,
                        ),
                        if (widget.onScan case final onScan?)
                          KButton(
                            label: strings.scanCode,
                            icon: KIcons.scan,
                            semanticIdentifier: 'scan',
                            onPressed: state.pairing ? null : onScan,
                          ),
                      ],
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

import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// What Files shows until Android grants access to shared storage, drawn from
/// plain values: why it's needed, and a button that opens Android's permission
/// page.
class StorageAccessView extends StatelessWidget {
  const StorageAccessView({required this.onAllow, super.key});

  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) => KAsk(
    title: 'Your files, all of them',
    reason:
        'Klaku Files shows the files on your phone, and moves, renames and throws '
        'them away as you ask, so it needs your leave to use your storage.',
    action: 'Allow access',
    onAction: onAllow,
  );
}

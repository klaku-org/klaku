import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../strings.dart';

/// What Files shows until Android grants access to shared storage, drawn from
/// plain values: why it's needed, and a button that opens Android's permission
/// page.
class StorageAccessView extends StatelessWidget {
  const StorageAccessView({required this.onAllow, super.key});

  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) => KAsk(
    title: stringsOf(context).accessTitle,
    reason: stringsOf(context).accessMessage,
    action: stringsOf(context).allowAccess,
    onAction: onAllow,
  );
}

import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// Asks for confirmation before deleting a note that has text.
Future<bool> confirmDelete(BuildContext context) =>
    showKConfirm(context, title: 'Delete this note?', confirmLabel: 'Delete', cancelLabel: 'Keep', danger: true);

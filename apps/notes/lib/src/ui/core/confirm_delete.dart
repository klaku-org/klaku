import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// Asks before a note with words in it is thrown away.
Future<bool> confirmDelete(BuildContext context) =>
    showKConfirm(context, title: 'Delete this note?', confirmLabel: 'Delete', cancelLabel: 'Keep', danger: true);

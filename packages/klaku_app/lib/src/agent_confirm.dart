import 'package:flutter/widgets.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// Asks the person in [context] whether an agent may do [command], which
/// destroys.
Future<bool> confirmForAgent(BuildContext context, AppCommand command) {
  final label = command.label(context);
  return showKConfirm(
    context,
    title: '$label?',
    message: KLocalizations.of(context).agentAsks,
    confirmLabel: label,
    danger: true,
  );
}

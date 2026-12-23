import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../data/services/folder_files.dart';
import '../strings.dart';

/// Asks for a name, for a new folder or to rename an item. Starts with
/// [initial] with its stem selected, so typing replaces the name but keeps the
/// extension. [onName] applies the name; if it fails, its message shows under
/// the field and the dialog stays open.
Future<void> showNameDialog(
  BuildContext context, {
  required String title,
  required String action,
  required String initial,
  required Future<void> Function(String name) onName,
}) => showKDialog<void>(
  context: context,
  builder: (context) => _NameDialog(title: title, action: action, initial: initial, onName: onName),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.action, required this.initial, required this.onName});

  final String title;
  final String action;
  final String initial;
  final Future<void> Function(String name) onName;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: _stemLength(widget.initial));
  String? _error;

  static int _stemLength(String name) {
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? name.length : dot;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    try {
      await widget.onName(_name.text);
      if (mounted) Navigator.of(context).pop();
    } on Exception catch (e) {
      if (!mounted) return;
      final strings = stringsOf(context);
      setState(
        () => _error = e is FolderFilesException ? strings.cannot(e.problem.name, e.name) : strings.failed('$e'),
      );
    }
  }

  @override
  Widget build(BuildContext context) => KDialog(
    title: widget.title,
    body: KTextField(
      controller: _name,
      autofocus: true,
      semanticLabel: stringsOf(context).name,
      errorText: _error,
      onSubmitted: (_) => _done(),
    ),
    actions: [
      KButton(
        label: KLocalizations.of(context).cancel,
        variant: KButtonVariant.ghost,
        onPressed: () => Navigator.of(context).pop(),
      ),
      KButton(label: widget.action, variant: KButtonVariant.primary, semanticIdentifier: 'name.done', onPressed: _done),
    ],
  );
}

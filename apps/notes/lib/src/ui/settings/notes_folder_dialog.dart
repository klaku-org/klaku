import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../data/services/home_dir.dart';
import '../../data/services/note_files.dart';

/// Asks where to store the notes, starting from [current]. [onChange] moves the
/// app there; if it fails, the reason is shown and the dialog stays open.
Future<void> showNotesFolderDialog(
  BuildContext context, {
  required String current,
  required Future<void> Function(String path) onChange,
}) => showKDialog<void>(
  context: context,
  builder: (context) => _NotesFolderDialog(current: current, onChange: onChange),
);

class _NotesFolderDialog extends StatefulWidget {
  const _NotesFolderDialog({required this.current, required this.onChange});

  final String current;
  final Future<void> Function(String path) onChange;

  @override
  State<_NotesFolderDialog> createState() => _NotesFolderDialogState();
}

class _NotesFolderDialogState extends State<_NotesFolderDialog> {
  late final _path = TextEditingController(text: shortenedPath(widget.current));
  String? _error;
  bool _busy = false;

  static String _expanded(String path) {
    final home = _home;
    return home != null && (path == '~' || path.startsWith('~/')) ? '$home${path.substring(1)}' : path;
  }

  @override
  void dispose() {
    _path.dispose();
    super.dispose();
  }

  Future<void> _browse() async {
    final chosen = await getDirectoryPath(initialDirectory: _expanded(_path.text.trim()), confirmButtonText: 'Choose');
    if (chosen != null) setState(() => _path.text = shortenedPath(chosen));
  }

  Future<void> _use() async {
    final path = _expanded(_path.text.trim());
    if (path.isEmpty) return setState(() => _error = 'Choose a folder.');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onChange(path);
      if (mounted) Navigator.of(context).pop();
    } on NoteFilesException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not use that folder: ${e.message}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return KDialog(
      title: 'Notes folder',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Each note is a text file in this folder. Choosing another starts Klaku Notes again '
            'over the notes there; the notes already here stay where they are.',
          ),
          const SizedBox(height: KSpace.s16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: KTextField(
                  controller: _path,
                  enabled: !_busy,
                  autofocus: true,
                  semanticLabel: 'Notes folder',
                  errorText: _error,
                  onSubmitted: (_) => _use(),
                ),
              ),
              // Android's picker gives a content URI, not a folder.
              if (defaultTargetPlatform != TargetPlatform.android) ...[
                const SizedBox(width: KSpace.s8),
                KButton(label: 'Browse…', onPressed: _busy ? null : _browse),
              ],
            ],
          ),
        ],
      ),
      actions: [
        KButton(
          label: 'Cancel',
          variant: KButtonVariant.ghost,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        KButton(label: 'Use this folder', variant: KButtonVariant.primary, onPressed: _busy ? null : _use),
      ],
    );
  }
}

final _home = homeDir;

/// [path] with the home folder abbreviated, e.g. `~/Notes` instead of
/// `/home/someone/Notes`.
String shortenedPath(String path) {
  final home = _home;
  return home != null && path.startsWith('$home/') ? '~${path.substring(home.length)}' : path;
}

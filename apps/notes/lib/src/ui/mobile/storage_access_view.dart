import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// What the app shows until Android grants access to keep notes in shared
/// storage, drawn from plain values: why it's needed, and a button that opens
/// Android's permission page.
class StorageAccessView extends StatelessWidget {
  const StorageAccessView({required this.notesFolder, required this.onAllow, super.key});

  /// Where the notes will be stored, as the user would find it.
  final String notesFolder;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) => KAsk(
    title: 'Your notes are files',
    reason:
        'Klaku Notes keeps each note as a text file in $notesFolder, where you can '
        'open them in other apps and sync them with your computer, so it needs your '
        'leave to use your storage.',
    action: 'Allow access',
    onAction: onAllow,
  );
}

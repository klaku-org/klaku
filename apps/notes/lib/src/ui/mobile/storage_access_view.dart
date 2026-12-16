import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// What the app shows until Android lets it keep notes in shared storage,
/// drawn from values alone: why it asks, and the way to Android's page for
/// saying yes.
class StorageAccessView extends StatelessWidget {
  const StorageAccessView({required this.notesFolder, required this.onAllow, super.key});

  /// Where the notes will go, as the user would find it.
  final String notesFolder;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) => KAsk(
        title: 'Your notes are files',
        reason: 'Klaku Notes keeps each note as a text file in $notesFolder, where you can '
            'open them in other apps and sync them with your computer, so it needs your '
            'leave to use your storage.',
        action: 'Allow access',
        onAction: onAllow,
      );
}

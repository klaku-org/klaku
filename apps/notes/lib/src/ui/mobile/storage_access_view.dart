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
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return KPage(
      child: Padding(
        padding: const EdgeInsets.all(KSpace.s24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Your notes are files', style: theme.typography.title.copyWith(color: theme.colors.ink)),
            const SizedBox(height: KSpace.s12),
            Text(
              'Klaku Notes keeps each note as a text file in $notesFolder, where you can '
              'open them in other apps and sync them with your computer, so it needs your '
              'leave to use your storage.',
              style: theme.typography.body.copyWith(color: theme.colors.inkMuted),
            ),
            const SizedBox(height: KSpace.s24),
            Align(
              alignment: Alignment.centerLeft,
              child: KButton(label: 'Allow access', variant: KButtonVariant.primary, onPressed: onAllow),
            ),
          ],
        ),
      ),
    );
  }
}

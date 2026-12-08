import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';


/// What the app shows until Android lets it keep notes in shared storage:
/// why it asks, and the way to Android's page for saying yes. Coming back
/// from there checks again.
class StorageAccessPage extends StatefulWidget {
  const StorageAccessPage({
    required this.notesFolder,
    required this.hasAccess,
    required this.askForAccess,
    required this.onGranted,
    super.key,
  });

  /// Where the notes will go, as the user would find it.
  final String notesFolder;
  final Future<bool> Function() hasAccess;
  final Future<void> Function() askForAccess;
  final VoidCallback onGranted;

  @override
  State<StorageAccessPage> createState() => _StorageAccessPageState();
}

class _StorageAccessPageState extends State<StorageAccessPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Before Android 11 the answer comes in a dialog, and is in when the ask
  /// returns; after, it comes on resuming from Settings.
  Future<void> _ask() async {
    await widget.askForAccess();
    await _check();
  }

  Future<void> _check() async {
    if (await widget.hasAccess()) widget.onGranted();
  }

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
              'Klaku Notes keeps each note as a text file in ${widget.notesFolder}, where you can '
              'open them in other apps and sync them with your computer, so it needs your '
              'leave to use your storage.',
              style: theme.typography.body.copyWith(color: theme.colors.inkMuted),
            ),
            const SizedBox(height: KSpace.s24),
            Align(
              alignment: Alignment.centerLeft,
              child: KButton(label: 'Allow access', variant: KButtonVariant.primary, onPressed: _ask),
            ),
          ],
        ),
      ),
    );
  }
}

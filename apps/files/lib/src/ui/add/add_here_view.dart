import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// What can be added to a folder, in the sheet opened by long-pressing an empty
/// cell or by the add button: a note, a folder, an app, or a file from
/// elsewhere. Each becomes a file in [folder], which the sheet says, since
/// that's what the desktop is. Options without a callback are omitted.
class AddHereView extends StatelessWidget {
  const AddHereView({required this.folder, this.onNote, this.onFolder, this.onApp, this.onFile, super.key});

  /// Where the item goes, as the user would find it, e.g. `Documents/Desktop`.
  final String folder;

  final VoidCallback? onNote;
  final VoidCallback? onFolder;
  final VoidCallback? onApp;
  final VoidCallback? onFile;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final grid = KLayoutGrid.of(context);
    KListRow row(String title, String subtitle, KFileIcon icon, VoidCallback onPressed, String id) => KListRow(
      leading: icon,
      title: Text(title),
      subtitle: Text(subtitle),
      divider: false,
      semanticIdentifier: id,
      onPressed: onPressed,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(grid.margin, 0, grid.margin, grid.gutter),
          child: Text(
            'Each one is a file in $folder',
            style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted),
          ),
        ),
        if (onNote case final onNote?)
          row(
            'New note',
            'Untitled.md, opens in Notes',
            const KFileIcon(swatch: KSwatchName.butter, icon: KIcons.stickyNote),
            onNote,
            'add.note',
          ),
        if (onFolder case final onFolder?)
          row(
            'New folder',
            'Opens in place',
            const KFileIcon(swatch: KSwatchName.sky, icon: KIcons.folderPlus),
            onFolder,
            'add.folder',
          ),
        if (onApp case final onApp?)
          row(
            'An app',
            'A file that starts it',
            const KFileIcon(swatch: KSwatchName.stone, icon: KIcons.layoutGrid),
            onApp,
            'add.app',
          ),
        if (onFile case final onFile?)
          row(
            'A file from elsewhere',
            'Moved here',
            const KFileIcon(swatch: KSwatchName.lilac, icon: KIcons.filePlus),
            onFile,
            'add.file',
          ),
      ],
    );
  }
}

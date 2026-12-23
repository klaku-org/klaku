import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../strings.dart';

/// What can be added to a folder, in the sheet opened by long-pressing an empty
/// cell or by the add button: a folder, an app, or a file from
/// elsewhere. Each becomes a file in [folder], which the sheet says, since
/// that's what the desktop is. Options without a callback are omitted.
class AddHereView extends StatelessWidget {
  const AddHereView({required this.folder, this.onFolder, this.onApp, this.onFile, super.key});

  /// Where the item goes, as the user would find it, e.g. `Documents/Desktop`.
  final String folder;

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
            stringsOf(context).eachIsFile(folder),
            style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted),
          ),
        ),
        if (onFolder case final onFolder?)
          row(
            stringsOf(context).newFolder,
            stringsOf(context).opensInPlace,
            const KFileIcon(swatch: KSwatchName.sky, icon: KIcons.folderPlus),
            onFolder,
            'add.folder',
          ),
        if (onApp case final onApp?)
          row(
            stringsOf(context).anApp,
            stringsOf(context).fileThatStarts,
            const KFileIcon(swatch: KSwatchName.stone, icon: KIcons.layoutGrid),
            onApp,
            'add.app',
          ),
        if (onFile case final onFile?)
          row(
            stringsOf(context).fileFromElsewhere,
            stringsOf(context).movedHere,
            const KFileIcon(swatch: KSwatchName.lilac, icon: KIcons.filePlus),
            onFile,
            'add.file',
          ),
      ],
    );
  }
}

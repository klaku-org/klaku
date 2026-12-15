import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// Asks where [what] should go, from [destinations]: the folders above,
/// those here and the places. The way to move things for a keyboard and a
/// screen reader, which do not drag.
Future<void> showMoveDialog(
  BuildContext context, {
  required String what,
  required List<({String name, String path})> destinations,
  required ValueChanged<String> onMove,
}) =>
    showKDialog<void>(
      context: context,
      builder: (dialog) => KDialog(
        title: 'Move $what to',
        body: destinations.isEmpty
            ? const Text('There is nowhere else to move it from here.')
            : KList.of(shrinkWrap: true, [
                for (final to in destinations)
                  KListRow(
                    leading: const KFileIcon(swatch: KSwatchName.sky, icon: KIcons.folder),
                    title: Text(to.name),
                    divider: false,
                    semanticIdentifier: 'move.${to.name}',
                    onPressed: () {
                      Navigator.of(dialog).pop();
                      onMove(to.path);
                    },
                  ),
              ]),
        actions: [KButton(label: 'Cancel', variant: KButtonVariant.ghost, onPressed: () => Navigator.of(dialog).pop())],
      ),
    );

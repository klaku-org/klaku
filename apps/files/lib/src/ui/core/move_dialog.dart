import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../strings.dart';

/// Asks where [what] should go, from [destinations]: the folders above, the
/// folders here, and the places. This is how to move items with a keyboard or
/// screen reader, which can't drag.
Future<void> showMoveDialog(
  BuildContext context, {
  required String what,
  required List<({String name, String path})> destinations,
  required ValueChanged<String> onMove,
}) => showKDialog<void>(
  context: context,
  builder: (dialog) => KDialog(
    title: stringsOf(context).moveWhatTo(what),
    body: destinations.isEmpty
        ? Text(stringsOf(context).nowhere)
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
    actions: [
      KButton(
        label: KLocalizations.of(dialog).cancel,
        variant: KButtonVariant.ghost,
        onPressed: () => Navigator.of(dialog).pop(),
      ),
    ],
  ),
);

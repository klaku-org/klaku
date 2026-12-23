import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../strings.dart';

/// The app's main screen once the keyboard is set up, drawn from plain values:
/// a field to try the keyboard, the learned words, the autocorrect setting, and
/// the active keyboard.
class SettingsView extends StatelessWidget {
  const SettingsView({
    required this.words,
    required this.autocorrect,
    required this.onWords,
    required this.onAutocorrect,
    required this.onChoose,
    super.key,
  });

  /// How many words the keyboard has learned.
  final int words;

  /// Whether autocorrect is on.
  final bool autocorrect;

  /// Opens the list of learned words.
  final VoidCallback onWords;
  final ValueChanged<bool> onAutocorrect;

  /// Opens the system's keyboard picker to switch to another keyboard.
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final grid = KLayoutGrid.of(context);
    final strings = stringsOf(context);
    return KPage(
      child: AppScreen(
        title: strings.keyboard,
        body: (context, heading) => ListView(
          children: [
            ?heading,
            Padding(
              padding: EdgeInsets.fromLTRB(grid.margin, 0, grid.margin, KSpace.s32),
              child: KField(
                label: strings.tryIt,
                child: KTextField(
                  placeholder: strings.typeHere,
                  maxLines: 4,
                  minLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ),
            ),
            KList.of(shrinkWrap: true, [
              KListRow(
                title: Text(strings.yourWordsRow),
                subtitle: Text(strings.keptOnPhone),
                meta: Text('$words'),
                trailing: const Icon(KIcons.chevronRight),
                semanticIdentifier: 'settings.words',
                onPressed: onWords,
              ),
              KListRow(
                title: Text(strings.correctTypos),
                subtitle: Text(strings.undoHint),
                semanticIdentifier: 'settings.autocorrect',
                semanticsToggled: autocorrect,
                onPressed: () => onAutocorrect(!autocorrect),
                trailing: ExcludeSemantics(
                  child: KSwitch(value: autocorrect, onChanged: onAutocorrect),
                ),
              ),
              KListRow(
                title: Text(strings.typingWith),
                subtitle: Text(strings.appName),
                semanticIdentifier: 'settings.keyboard',
                onPressed: onChoose,
              ),
            ]),
            Padding(
              padding: EdgeInsets.fromLTRB(grid.margin, KSpace.s32, grid.margin, KSpace.s32),
              child: Text(strings.noInternet, style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted)),
            ),
          ],
        ),
      ),
    );
  }
}

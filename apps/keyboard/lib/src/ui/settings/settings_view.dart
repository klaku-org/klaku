import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

/// The app as opened once the keyboard is set up, drawn from values alone:
/// a field to try it in, the words it has learned, whether it corrects
/// typos, and the keyboard typed with.
class SettingsView extends StatelessWidget {
  const SettingsView({
    required this.words,
    required this.autocorrect,
    required this.onWords,
    required this.onAutocorrect,
    required this.onChoose,
    super.key,
  });

  /// How many words it has learned.
  final int words;

  /// Whether a word is corrected as it is ended.
  final bool autocorrect;

  /// The words learned, opened.
  final VoidCallback onWords;
  final ValueChanged<bool> onAutocorrect;

  /// The system's list of keyboards, to type with another.
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final grid = KLayoutGrid.of(context);
    return KPage(
      child: AppScreen(
        title: 'keyboard',
        body: (context, heading) => ListView(
          children: [
            ?heading,
            Padding(
              padding: EdgeInsets.fromLTRB(grid.margin, 0, grid.margin, KSpace.s32),
              child: const KField(
                label: 'Try it',
                child: KTextField(
                  placeholder: 'Type here',
                  maxLines: 4,
                  minLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ),
            ),
            KList.of(shrinkWrap: true, [
              KListRow(
                title: const Text('Your words'),
                subtitle: const Text('Kept on this phone'),
                meta: Text('$words'),
                trailing: const Icon(KIcons.chevronRight),
                semanticIdentifier: 'settings.words',
                onPressed: onWords,
              ),
              KListRow(
                title: const Text('Correct typos'),
                subtitle: const Text('Backspace straight after undoes it'),
                semanticIdentifier: 'settings.autocorrect',
                semanticsToggled: autocorrect,
                onPressed: () => onAutocorrect(!autocorrect),
                trailing: ExcludeSemantics(
                  child: KSwitch(value: autocorrect, onChanged: onAutocorrect),
                ),
              ),
              KListRow(
                title: const Text('Typing with'),
                subtitle: const Text('Klaku Keyboard'),
                semanticIdentifier: 'settings.keyboard',
                onPressed: onChoose,
              ),
            ]),
            Padding(
              padding: EdgeInsets.fromLTRB(grid.margin, KSpace.s32, grid.margin, KSpace.s32),
              child: Text(
                'No internet access. What you type stays on this phone.',
                style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

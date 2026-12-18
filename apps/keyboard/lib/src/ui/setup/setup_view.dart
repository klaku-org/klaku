import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/setup_step.dart';

/// The app as opened from the launcher on the phone, drawn from values
/// alone: the two steps the system asks for before a keyboard can be typed
/// with, a field to try it in, whether it corrects words, and the words it
/// has learned.
class SetupView extends StatelessWidget {
  const SetupView({
    required this.step,
    required this.words,
    this.autocorrect = true,
    this.onAutocorrect,
    required this.onTurnOn,
    required this.onChoose,
    required this.onAdd,
    required this.onForget,
    super.key,
  });

  /// How far setting up is; null until the system has said.
  final SetupStep? step;

  /// The words the keyboard has learned, A to Z.
  final List<String> words;

  final VoidCallback onTurnOn;
  final VoidCallback onChoose;

  /// A word typed by hand to add: whether it was one, and was added.
  final bool Function(String word) onAdd;
  final ValueChanged<String> onForget;

  /// Whether a word is corrected as it is ended, and turning that on or
  /// off; null leaves the setting out.
  final bool autocorrect;
  final ValueChanged<bool>? onAutocorrect;

  @override
  Widget build(BuildContext context) {
    final grid = KLayoutGrid.of(context);
    final step = this.step;
    return KPage(
      child: ListView(
        children: [
          const KPageTitle(title: 'keyboard'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: grid.margin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KStep(
                  number: 1,
                  title: 'turn it on',
                  body: 'Turn Klaku Keyboard on in the system\'s list of keyboards. Android warns that a keyboard could collect what is typed: this one keeps only the words it learns from you, on this phone, listed below to see and delete, and it cannot reach the network to send anything anywhere.',
                  done: step == SetupStep.on || step == SetupStep.chosen,
                  action: KButton(label: 'turn on', variant: step == SetupStep.off ? KButtonVariant.primary : KButtonVariant.secondary, onPressed: onTurnOn),
                ),
                KStep(
                  number: 2,
                  title: 'choose it',
                  body: 'Then choose it as the keyboard to type with.',
                  done: step == SetupStep.chosen,
                  action: KButton(label: 'choose', variant: step == SetupStep.on ? KButtonVariant.primary : KButtonVariant.secondary, onPressed: step == SetupStep.off ? null : onChoose),
                ),
                KStep(
                  number: 3,
                  title: 'try it',
                  done: false,
                  action: const KTextField(placeholder: 'Type here', maxLines: 4, minLines: 2, textCapitalization: TextCapitalization.sentences),
                ),
              ],
            ),
          ),
          if (onAutocorrect case final onAutocorrect?)
            KListRow(
              title: const Text('Correct typos'),
              subtitle: const Text('As a word is ended; backspace undoes it'),
              semanticIdentifier: 'setup.autocorrect',
              semanticsToggled: autocorrect,
              onPressed: () => onAutocorrect(!autocorrect),
              trailing: ExcludeSemantics(child: KSwitch(value: autocorrect, onChanged: onAutocorrect)),
            ),
          const SizedBox(height: KSpace.s32),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: grid.margin),
            child: _YourWords(words: words, onAdd: onAdd, onForget: onForget),
          ),
        ],
      ),
    );
  }
}

/// The words the keyboard has learned, A to Z, each to delete, and a field
/// to add one; the keyboard reads them again at the next field.
class _YourWords extends StatefulWidget {
  const _YourWords({required this.words, required this.onAdd, required this.onForget});

  final List<String> words;
  final bool Function(String word) onAdd;
  final ValueChanged<String> onForget;

  @override
  State<_YourWords> createState() => _YourWordsState();
}

class _YourWordsState extends State<_YourWords> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _add(String word) {
    if (widget.onAdd(word)) _field.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final learned = widget.words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('your words', style: theme.typography.title.copyWith(color: colors.ink)),
            const SizedBox(width: KSpace.s8),
            Text('${learned.length}', style: theme.typography.caption.copyWith(color: colors.inkMuted)),
          ],
        ),
        const SizedBox(height: KSpace.s8),
        Text(
          'Words of your own, suggested as you type and never corrected. Tap a word in quotes above the keys to keep it as you typed it, and it is learned. They stay on this phone, out of its backups.',
          style: theme.typography.body.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: KSpace.s12),
        KTextField(controller: _field, placeholder: 'Add a word', textInputAction: TextInputAction.done, onSubmitted: _add),
        const SizedBox(height: KSpace.s8),
        for (final word in learned)
          SizedBox(
            height: KSpace.s48,
            child: Row(
              children: [
                Expanded(child: Text(word, style: theme.typography.body.copyWith(color: colors.ink))),
                KIconButton(icon: KIcons.trash, tooltip: 'Delete $word', onPressed: () => widget.onForget(word)),
              ],
            ),
          ),
        const SizedBox(height: KSpace.s32),
      ],
    );
  }
}

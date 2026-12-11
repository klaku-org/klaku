import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../data/services/keyboard_setup.dart';
import 'setup_view_model.dart';

/// The app as opened from the launcher on the phone: the two steps the
/// system asks for before a keyboard can be typed with, and a field to try
/// it in.
class SetupPage extends StatefulWidget {
  const SetupPage({required this.viewModel, super.key});

  final SetupViewModel viewModel;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  SetupViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final grid = KLayoutGrid.of(context);
    return KPage(
      child: ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.words]),
        builder: (context, _) {
          final step = _vm.step;
          return ListView(
            children: [
              const KPageTitle(title: 'keyboard'),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: grid.margin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Step(
                      number: 1,
                      title: 'turn it on',
                      body: 'Turn Klaku Keyboard on in the system\'s list of keyboards. Android warns that a keyboard could collect what is typed: this one keeps only the words it learns from you, on this phone, listed below to see and delete, and it cannot reach the network to send anything anywhere.',
                      done: step == SetupStep.on || step == SetupStep.chosen,
                      action: KButton(label: 'turn on', variant: step == SetupStep.off ? KButtonVariant.primary : KButtonVariant.secondary, onPressed: _vm.turnOn),
                    ),
                    _Step(
                      number: 2,
                      title: 'choose it',
                      body: 'Then choose it as the keyboard to type with.',
                      done: step == SetupStep.chosen,
                      action: KButton(label: 'choose', variant: step == SetupStep.on ? KButtonVariant.primary : KButtonVariant.secondary, onPressed: step == SetupStep.off ? null : _vm.choose),
                    ),
                    _Step(
                      number: 3,
                      title: 'try it',
                      done: false,
                      action: const KTextField(placeholder: 'Type here', maxLines: 4, minLines: 2, textCapitalization: TextCapitalization.sentences),
                    ),
                    _YourWords(viewModel: _vm),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A step: its number and title, large and light, what it asks, and the
/// control that does it.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.done, required this.action, this.body});

  final int number;
  final String title;
  final String? body;
  final bool done;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: KSpace.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('$number', style: theme.typography.title.copyWith(color: colors.accentInk)),
              const SizedBox(width: KSpace.s12),
              Expanded(child: Text(title, style: theme.typography.title.copyWith(color: colors.ink))),
              if (done) Semantics(label: 'Done', child: Icon(KIcons.check, color: colors.accentInk)),
            ],
          ),
          if (body case final body?) ...[
            const SizedBox(height: KSpace.s8),
            Text(body, style: theme.typography.body.copyWith(color: colors.inkMuted)),
          ],
          const SizedBox(height: KSpace.s12),
          action,
        ],
      ),
    );
  }
}

/// The words the keyboard has learned, A to Z, each to delete, and a field
/// to add one; the keyboard reads them again at the next field.
class _YourWords extends StatefulWidget {
  const _YourWords({required this.viewModel});

  final SetupViewModel viewModel;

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
    if (widget.viewModel.add(word)) _field.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final learned = widget.viewModel.words.words.learned;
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
          'Words of your own, learned once you have typed one twice, and suggested as you type. They stay on this phone, out of its backups.',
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
                KIconButton(icon: KIcons.trash, tooltip: 'Delete $word', onPressed: () => widget.viewModel.forget(word)),
              ],
            ),
          ),
        const SizedBox(height: KSpace.s32),
      ],
    );
  }
}

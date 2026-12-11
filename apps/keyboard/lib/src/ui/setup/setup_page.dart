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
        listenable: _vm,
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
                      body: 'Turn Klaku Keyboard on in the system\'s list of keyboards. Android warns that a keyboard could collect what is typed: this one keeps nothing, and cannot reach the network to send it anywhere.',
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

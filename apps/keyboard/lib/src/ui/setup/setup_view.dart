import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/setup_step.dart';

/// The app's screen before the keyboard can be used, drawn from plain values:
/// the two steps the system requires, with the current one as the primary
/// action.
class SetupView extends StatelessWidget {
  const SetupView({required this.step, required this.onTurnOn, required this.onChoose, super.key});

  /// Setup progress: disabled, or enabled but not selected.
  final SetupStep step;

  final VoidCallback onTurnOn;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final grid = KLayoutGrid.of(context);
    final on = step != SetupStep.off;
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
                  body: 'Android will warn that a keyboard can see what you type. This one has no internet access.',
                  done: on,
                  action: KButton(
                    label: 'Turn on',
                    variant: on ? KButtonVariant.secondary : KButtonVariant.primary,
                    onPressed: onTurnOn,
                  ),
                ),
                KStep(
                  number: 2,
                  title: 'choose it',
                  body: 'Then pick it as the keyboard you type with.',
                  done: false,
                  action: KButton(
                    label: 'Choose',
                    variant: on ? KButtonVariant.primary : KButtonVariant.secondary,
                    disabledReason: 'Turn it on first',
                    onPressed: on ? onChoose : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

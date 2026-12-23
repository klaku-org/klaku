import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/setup_step.dart';
import '../strings.dart';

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
    final strings = stringsOf(context);
    return KPage(
      child: ListView(
        children: [
          KPageTitle(title: strings.keyboard),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: grid.margin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KStep(
                  number: 1,
                  title: strings.turnItOn,
                  body: strings.turnOnBody,
                  done: on,
                  action: KButton(
                    label: strings.turnOn,
                    variant: on ? KButtonVariant.secondary : KButtonVariant.primary,
                    onPressed: onTurnOn,
                  ),
                ),
                KStep(
                  number: 2,
                  title: strings.chooseIt,
                  body: strings.chooseBody,
                  done: false,
                  action: KButton(
                    label: strings.choose,
                    variant: on ? KButtonVariant.primary : KButtonVariant.secondary,
                    disabledReason: strings.turnOnFirst,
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

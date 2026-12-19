import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../components/button.dart';
import '../components/page.dart';
import '../foundation/grid.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/async_press.dart';
import '../theme/theme.dart';

/// A setting whose control goes under its name, ruled off as a row is: a
/// colour to choose, a size, anything wider than a switch. A setting that
/// is on or off is a [KListRow] with a [KSwitch], the whole row pressed.
///
/// On the margin, as every row's words are; [description] under the title
/// where the title does not say it all, both set as a [KListRow]'s name and
/// line are, so a setting and a row beside it read as one list.
class KSetting extends StatelessWidget {
  const KSetting({required this.title, required this.child, this.description, super.key});

  final String title;
  final String? description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.rule)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: KLayoutGrid.of(context).margin, vertical: theme.density.rowPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.typography.name.copyWith(color: colors.ink)),
            if (description case final description?)
              Text(description, style: theme.typography.caption.copyWith(color: colors.inkMuted)),
            const SizedBox(height: KSpace.s8),
            child,
          ],
        ),
      ),
    );
  }
}

/// One step of setting something up: its [number] in the accent and its
/// [title], large and light; what it asks, in [body]; and the [action] that
/// does it. [done] ticks it, and a screen reader hears so. The step to do
/// now gives its action the primary button; the rest, secondary.
class KStep extends StatelessWidget {
  const KStep({
    required this.number,
    required this.title,
    required this.done,
    required this.action,
    this.body,
    super.key,
  });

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
          MergeSemantics(
            child: Row(
              children: [
                Text('$number', style: theme.typography.title.copyWith(color: colors.accentInk)),
                const SizedBox(width: KSpace.s12),
                Expanded(
                  child: Text(title, style: theme.typography.title.copyWith(color: colors.ink)),
                ),
                if (done)
                  Semantics(
                    label: KLocalizations.of(context).done,
                    child: Icon(KIcons.check, color: colors.accentInk),
                  ),
              ],
            ),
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

/// A question asked where the thing is, rather than in a dialog over it:
/// `Forget “klaku”?`, with a way out and a way on. For what is small and
/// can be asked in a line; a dialog ([showKConfirm]) for what needs saying.
///
/// [danger] makes the way on a danger button. Where it must leave the
/// focus in a field, as a keyboard's does, [takesFocus] is off.
class KConfirmInline extends StatelessWidget {
  const KConfirmInline({
    required this.question,
    required this.confirmLabel,
    required this.onAnswer,
    this.cancelLabel,
    this.danger = false,
    this.takesFocus = true,
    this.semanticIdentifier,
    super.key,
  });

  final String question;

  /// Lower case, as chrome is: `forget`.
  final String confirmLabel;

  /// The way out; `keep`, in the app's language, when null.
  final String? cancelLabel;

  /// True for the way on, false for the way out.
  final ValueChanged<bool> onAnswer;

  final bool danger;
  final bool takesFocus;

  /// The buttons' are this and `.confirm`, `.cancel`.
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        children: [
          Expanded(
            child: Text(
              question,
              style: theme.typography.body.copyWith(color: theme.colors.ink),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          KButton(
            label: cancelLabel ?? KLocalizations.of(context).keep,
            variant: KButtonVariant.ghost,
            takesFocus: takesFocus,
            semanticIdentifier: semanticIdentifier == null ? null : '$semanticIdentifier.cancel',
            onPressed: () => onAnswer(false),
          ),
          const SizedBox(width: KSpace.s8),
          KButton(
            label: confirmLabel,
            variant: danger ? KButtonVariant.danger : KButtonVariant.primary,
            takesFocus: takesFocus,
            semanticIdentifier: semanticIdentifier == null ? null : '$semanticIdentifier.confirm',
            onPressed: () => onAnswer(true),
          ),
        ],
      ),
    );
  }
}

/// A control in a form, with its [label] over it, [help] under it, and,
/// once a field is left wrong, [error] in place of the help, which says
/// what to do. The label is strong and short, as a row's title; the help
/// and the error the small print.
class KField extends StatelessWidget {
  const KField({required this.label, required this.child, this.help, this.error, super.key});

  final String label;
  final String? help;
  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final error = this.error;
    final under = error ?? help;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.typography.label.copyWith(color: colors.ink)),
        const SizedBox(height: KSpace.s4),
        child,
        if (under != null) ...[
          const SizedBox(height: KSpace.s4),
          Semantics(
            liveRegion: error != null,
            child: Text(
              under,
              style: theme.typography.bodySmall.copyWith(color: error != null ? colors.dangerInk : colors.inkMuted),
            ),
          ),
        ],
      ],
    );
  }
}

/// A screen that asks leave before an app can do its work: what it needs,
/// why, and the one way to say yes, as an app that keeps its files where
/// other apps can reach them asks for storage. The question is the
/// screen's: [title] large and light, [reason] under it, muted, and
/// [action] the primary button, all centred in the room.
class KAsk extends StatelessWidget {
  const KAsk({required this.title, required this.reason, required this.action, required this.onAction, super.key});

  final String title;
  final String reason;

  /// The button's words: `Allow access`.
  final String action;
  final KPressCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return KPage(
      child: Padding(
        padding: const EdgeInsets.all(KSpace.s24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: theme.typography.title.copyWith(color: theme.colors.ink)),
            ),
            const SizedBox(height: KSpace.s12),
            Text(reason, style: theme.typography.body.copyWith(color: theme.colors.inkMuted)),
            const SizedBox(height: KSpace.s24),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: KButton(
                label: action,
                variant: KButtonVariant.primary,
                semanticIdentifier: 'ask.allow',
                onPressed: onAction,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

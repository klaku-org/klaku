import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../components/button.dart';
import '../components/page.dart';
import '../foundation/grid.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/async_press.dart';
import '../theme/theme.dart';

/// A setting with its control below its name, divided like a list row: a color
/// picker, a size, anything wider than a switch. An on/off setting is a
/// [KListRow] with a [KSwitch] instead, the whole row pressable.
///
/// Aligned to the margin like every row's text. [description] goes under the
/// title when the title doesn't say it all, both styled like a [KListRow]'s
/// name and detail line, so settings and rows read as one list.
///
/// {@category Patterns}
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

/// One setup step: its [number] in the accent and its [title], large and light;
/// what it asks, in [body]; and the [action] that does it. [done] checks it
/// off, and screen readers announce that. The current step's action is a
/// primary button; the others are secondary.
///
/// {@category Patterns}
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

/// A confirmation asked inline, next to the thing itself rather than in a
/// dialog over it, e.g. `Forget “klaku”?`, with cancel and confirm buttons. For
/// small questions that fit in a line; use a dialog ([showKConfirm]) for
/// anything needing explanation.
///
/// [danger] makes the confirm button a danger button. Where focus must stay in
/// a field, as on a keyboard, set [takesFocus] to false.
///
/// {@category Patterns}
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

  /// The confirm label, lowercase like other chrome text, e.g. `forget`.
  final String confirmLabel;

  /// The cancel label. Defaults to the localized `keep`.
  final String? cancelLabel;

  /// Called with true for confirm, false for cancel.
  final ValueChanged<bool> onAnswer;

  final bool danger;
  final bool takesFocus;

  /// The buttons get this plus `.confirm` and `.cancel`.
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

/// A form control with its [label] above it and [help] below it. Once a field
/// has been left with an invalid value, [error] replaces the help and should
/// say how to fix it. The label is bold and short, like a row's title; the help
/// and error are small print.
///
/// {@category Patterns}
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

/// A screen asking for a permission before an app can work: what it needs, why,
/// and one button to grant it, e.g. an app that stores files where other apps
/// can reach them asking for storage access. The question fills the screen:
/// [title] large and light, [reason] below it, muted, and [action] as the
/// primary button, all centred.
///
/// {@category Patterns}
class KAsk extends StatelessWidget {
  const KAsk({required this.title, required this.reason, required this.action, required this.onAction, super.key});

  final String title;
  final String reason;

  /// The button label, e.g. `Allow access`.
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

import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';
import 'button.dart';

/// Shows a modal dialog built by [builder] over a scrim, and returns the value
/// it's popped with. Escape, or a click on the scrim if [barrierDismissible],
/// closes it with null.
///
/// {@category Feedback}
Future<T?> showKDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final theme = KlakuTheme.of(context);
  final motion = KMotion.of(context);
  final navigator = Navigator.of(context);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  return navigator.push<T>(
    RawDialogRoute<T>(
      barrierDismissible: barrierDismissible,
      barrierLabel: KLocalizations.of(context).dismiss,
      // The page's, whatever ground the dialog was opened from.
      barrierColor: theme.scheme.colors.scrim,
      transitionDuration: motion.standard,
      pageBuilder: (context, animation, secondaryAnimation) => themes.wrap(builder(context)),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: KMotion.enter, reverseCurve: KMotion.exit);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(curved), child: child),
        );
      },
    ),
  );
}

/// Asks the user to confirm an action, and returns whether they did. [danger]
/// makes the confirm button a danger button, for irreversible actions.
///
/// {@category Feedback}
Future<bool> showKConfirm(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  String? cancelLabel,
  bool danger = false,
}) async {
  final confirmed = await showKDialog<bool>(
    context: context,
    builder: (context) => KDialog(
      title: title,
      body: message == null ? null : Text(message),
      actions: [
        KButton(
          label: cancelLabel ?? KLocalizations.of(context).cancel,
          onPressed: () => Navigator.pop(context, false),
        ),
        KButton(
          label: confirmLabel,
          variant: danger ? KButtonVariant.danger : KButtonVariant.primary,
          autofocus: true,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// A dialog panel: [title], then [body], then [actions] at the end, with the
/// main action last. Raised, with a window shadow, and at most [width] wide.
///
/// With [onClose], a close button ends the title row, its icon aligned with the
/// panel's padding so it lines up with the body's edge. For dialogs without a
/// Cancel button.
///
/// {@category Feedback}
class KDialog extends StatelessWidget {
  const KDialog({required this.title, this.body, this.actions = const [], this.onClose, this.width = 400, super.key});

  final String title;
  final VoidCallback? onClose;
  final Widget? body;
  final List<Widget> actions;
  final double width;

  // Raised over the page, whatever opened it.
  @override
  Widget build(BuildContext context) => KTone.raised(fill: false, child: Builder(builder: _dialog));

  Widget _dialog(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final insets = MediaQuery.viewInsetsOf(context);
    return Padding(
      padding: insets + const EdgeInsets.all(KSpace.s24),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: title,
            child: Container(
              padding: const EdgeInsets.all(KSpace.s24),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: const BorderRadius.all(KRadius.overlay),
                border: Border.all(color: colors.rule),
                boxShadow: theme.shadows.window,
              ),
              child: DefaultTextStyle(
                style: theme.typography.bodySmall.copyWith(color: colors.inkMuted),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(title, style: theme.typography.headline.copyWith(color: colors.ink)),
                        ),
                        if (onClose case final close?)
                          Transform.translate(
                            offset: Offset(KIconButton.opticalInset(context), 0),
                            child: KIconButton(
                              icon: KIcons.x,
                              tooltip: KLocalizations.of(context).close,
                              onPressed: close,
                            ),
                          ),
                      ],
                    ),
                    if (body case final body?) ...[
                      const SizedBox(height: KSpace.s8),
                      Flexible(child: SingleChildScrollView(child: body)),
                    ],
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: KSpace.s24),
                      Wrap(alignment: WrapAlignment.end, spacing: KSpace.s8, runSpacing: KSpace.s8, children: actions),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

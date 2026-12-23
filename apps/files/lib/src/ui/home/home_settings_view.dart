import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../strings.dart';

/// Home's settings sheet: whether the wallpaper shows through frosted surfaces
/// in every app. It's a Klaku-wide setting rather than home's own, and the
/// sheet says so.
class HomeSettingsView extends StatelessWidget {
  const HomeSettingsView({required this.transparency, this.onTransparency, super.key});

  final bool transparency;
  final ValueChanged<bool>? onTransparency;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final grid = KLayoutGrid.of(context);
    final onTransparency = this.onTransparency;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(grid.margin, 0, grid.margin, grid.gutter),
          child: Text(
            stringsOf(context).forEveryApp,
            style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted),
          ),
        ),
        KListRow(
          title: Text(stringsOf(context).transparency),
          subtitle: Text(stringsOf(context).transparencyHint),
          divider: false,
          semanticIdentifier: 'settings.transparency',
          semanticsToggled: transparency,
          onPressed: onTransparency == null ? null : () => onTransparency(!transparency),
          trailing: ExcludeSemantics(
            child: KSwitch(value: transparency, onChanged: onTransparency),
          ),
        ),
      ],
    );
  }
}

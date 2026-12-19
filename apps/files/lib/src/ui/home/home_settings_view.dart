import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// What home's settings sheet holds: whether the wallpaper shows through,
/// frosted, behind every app. It is Klaku's setting, not home's alone, as
/// Windows' "Transparency effects" are the system's, which the sheet says.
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
          child: Text('For every Klaku app', style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted)),
        ),
        KListRow(
          title: const Text('Transparency effects'),
          subtitle: const Text('The wallpaper shows through, frosted'),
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

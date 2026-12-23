import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';
import 'menu.dart';
import 'surface.dart';

/// Selection handles for touch screens: small accent-colored squares hanging
/// from the ends of the selection, with the caret's handle on a short stem.
///
/// {@category Buttons and inputs}
class KTextSelectionControls extends TextSelectionControls with TextSelectionHandleControls {
  static const _side = KSpace.s24;
  static const _block = KSpace.s12;

  @override
  Size getHandleSize(double textLineHeight) => const Size(_side, _side);

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) => switch (type) {
    TextSelectionHandleType.left => const Offset(_block, 0),
    TextSelectionHandleType.right => Offset.zero,
    TextSelectionHandleType.collapsed => const Offset(_side / 2, 0),
  };

  @override
  Widget buildHandle(BuildContext context, TextSelectionHandleType type, double textLineHeight, [VoidCallback? onTap]) {
    final color = KlakuTheme.of(context).colors.accent;
    final block = Container(width: _block, height: _block, color: color);
    final Widget handle = switch (type) {
      TextSelectionHandleType.left => Align(alignment: Alignment.topLeft, child: block),
      TextSelectionHandleType.right => Align(alignment: Alignment.topLeft, child: block),
      TextSelectionHandleType.collapsed => Column(
        children: [
          Container(width: KStroke.focus, height: KSpace.s4, color: color),
          block,
        ],
      ),
    };
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onTap,
      child: SizedBox(width: _side, height: _side, child: handle),
    );
  }
}

/// The shared selection controls instance for text fields.
///
/// {@category Buttons and inputs}
final kTextSelectionControls = KTextSelectionControls();

/// A text field's context menu with cut, copy, paste and so on: on a phone a
/// row of text buttons above the selection, elsewhere a menu at the pointer.
///
/// {@category Buttons and inputs}
Widget kTextContextMenu(BuildContext context, EditableTextState state) =>
    KTextContextMenu(anchors: state.contextMenuAnchors, items: state.contextMenuButtonItems);

/// {@category Buttons and inputs}
class KTextContextMenu extends StatelessWidget {
  const KTextContextMenu({required this.anchors, required this.items, super.key});

  final TextSelectionToolbarAnchors anchors;
  final List<ContextMenuButtonItem> items;

  static String labelOf(BuildContext context, ContextMenuButtonItem item) {
    final words = KLocalizations.of(context);
    return switch (item.type) {
      ContextMenuButtonType.cut => words.cut,
      ContextMenuButtonType.copy => words.copy,
      ContextMenuButtonType.paste => words.paste,
      ContextMenuButtonType.selectAll => words.selectAll,
      ContextMenuButtonType.lookUp => words.lookUp,
      ContextMenuButtonType.searchWeb => words.searchWeb,
      ContextMenuButtonType.share => words.share,
      ContextMenuButtonType.delete => words.delete,
      ContextMenuButtonType.liveTextInput => words.scanText,
      ContextMenuButtonType.custom => item.label ?? '',
    };
  }

  // Raised over the page, whatever field it is for.
  @override
  Widget build(BuildContext context) =>
      items.isEmpty ? const SizedBox.shrink() : KTone.raised(fill: false, child: Builder(builder: _toolbar));

  Widget _toolbar(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final touch = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => true,
      _ => false,
    };
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    Offset local(Offset global) => overlay?.globalToLocal(global) ?? global;

    final panel = Container(
      padding: touch ? EdgeInsets.zero : const EdgeInsets.symmetric(vertical: KSpace.s4),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border.all(color: colors.rule),
        borderRadius: const BorderRadius.all(KRadius.overlay),
        boxShadow: theme.shadows.overlay,
      ),
      child: touch
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [for (final item in items) _Item(item: item, horizontal: true)],
            )
          : IntrinsicWidth(
              child: Column(
                // As tall as its items, not the window it is laid out in.
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final item in items) _Item(item: item, horizontal: false)],
              ),
            ),
    );

    return TextFieldTapRegion(
      child: CustomSingleChildLayout(
        delegate: _AtAnchor(
          above: local(anchors.primaryAnchor),
          below: local(anchors.secondaryAnchor ?? anchors.primaryAnchor),
          toolbar: touch,
        ),
        child: panel,
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item, required this.horizontal});

  final ContextMenuButtonItem item;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    return Padding(
      padding: horizontal ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: KSpace.s4),
      child: KSurface(
        onPressed: item.onPressed,
        enlargeHitArea: false,
        focusAsHighlight: true,
        fadeWhenDisabled: false,
        height: KMenuSizes.itemHeight(theme.density),
        constraints: BoxConstraints(minWidth: horizontal ? 0 : KMenuSizes.minWidth(theme.density) - KSpace.s8),
        padding: const EdgeInsets.symmetric(horizontal: KSpace.s12),
        alignment: horizontal ? Alignment.center : Alignment.centerLeft,
        child: Text(KTextContextMenu.labelOf(context, item), style: theme.typography.item.copyWith(color: colors.ink)),
      ),
    );
  }
}

/// Positions a toolbar above [above], or below [below] when there's no room; or
/// a menu with its corner at [above], kept on screen.
class _AtAnchor extends SingleChildLayoutDelegate {
  _AtAnchor({required this.above, required this.below, required this.toolbar});

  final Offset above;
  final Offset below;
  final bool toolbar;

  static const _margin = KSpace.s8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(constraints.biggest).deflate(const EdgeInsets.all(_margin));

  @override
  Offset getPositionForChild(Size size, Size child) {
    double x, y;
    if (toolbar) {
      x = above.dx - child.width / 2;
      y = above.dy - child.height - _margin;
      if (y < _margin) y = below.dy + _margin * 3;
    } else {
      x = above.dx + child.width > size.width - _margin ? above.dx - child.width : above.dx;
      y = above.dy + child.height > size.height - _margin ? above.dy - child.height : above.dy;
    }
    double clamp(double v, double max) => v.clamp(_margin, max < _margin ? _margin : max);
    return Offset(clamp(x, size.width - _margin - child.width), clamp(y, size.height - _margin - child.height));
  }

  @override
  bool shouldRelayout(_AtAnchor old) => above != old.above || below != old.below || toolbar != old.toolbar;
}

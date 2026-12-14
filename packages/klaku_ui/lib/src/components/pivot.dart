import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';
import 'surface.dart';

/// One view of a [KPivot]: its [label], lower case as chrome's words are,
/// and what it shows.
@immutable
class KPivotItem {
  const KPivotItem({required this.label, required this.builder, this.semanticIdentifier});

  /// See [KPressable.semanticIdentifier]: its header's.
  final String? semanticIdentifier;

  final String label;
  final WidgetBuilder builder;
}

/// Views side by side under headers, after Metro's pivot: each header a
/// large, light word, the one shown in the ink and underlined, the others
/// muted; the row of them runs off the window's edge, to say there is more.
///
/// A swipe moves to the next view and its header with it; a header pressed,
/// or the arrow keys on the headers, show its view. What Metro left to be
/// found is shown: the headers are buttons, the shown one is underlined, and
/// a screen reader hears tabs.
class KPivot extends StatefulWidget {
  const KPivot({required this.items, this.initial = 0, this.onChanged, this.semanticIdentifier, super.key});

  /// See [KPressable.semanticIdentifier]: its row of headers', each of which
  /// has its own ([KPivotItem.semanticIdentifier]).
  final String? semanticIdentifier;

  final List<KPivotItem> items;
  final int initial;

  /// Which view is shown, when it changes.
  final ValueChanged<int>? onChanged;

  @override
  State<KPivot> createState() => _KPivotState();
}

class _KPivotState extends State<KPivot> {
  late int _shown = widget.initial;
  late final PageController _pages = PageController(initialPage: widget.initial);
  late List<GlobalKey> _headers = _keys();

  List<GlobalKey> _keys() => [for (final _ in widget.items) GlobalKey()];

  @override
  void didUpdateWidget(KPivot old) {
    super.didUpdateWidget(old);
    if (old.items.length != widget.items.length) _headers = _keys();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _show(int index, {required bool move}) {
    if (index < 0 || index >= widget.items.length) return;
    final motion = KMotion.of(context);
    if (move) {
      if (motion.slow == Duration.zero) {
        _pages.jumpToPage(index);
      } else {
        _pages.animateToPage(index, duration: motion.slow, curve: KMotion.enter);
      }
    }
    if (index == _shown) return;
    setState(() => _shown = index);
    widget.onChanged?.call(index);
    if (_headers[index].currentContext case final header?) {
      Scrollable.ensureVisible(header, duration: motion.standard, curve: KMotion.enter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final grid = KLayoutGrid.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowRight): () => _show(_shown + 1, move: true),
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _show(_shown - 1, move: true),
          },
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsetsDirectional.only(start: grid.margin - KLayoutGrid.tight, end: grid.margin, top: grid.margin),
            child: Semantics(
              role: SemanticsRole.tabBar,
              identifier: widget.semanticIdentifier,
              container: true,
              explicitChildNodes: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, item) in widget.items.indexed)
                    KSurface(
                      key: _headers[i],
                      onPressed: () => _show(i, move: true),
                      selected: i == _shown,
                      semanticsRole: SemanticsRole.tab,
                      semanticLabel: item.label,
                      semanticIdentifier: item.semanticIdentifier,
                      enlargeHitArea: false,
                      // Shown, a header is its underline, not a fill.
                      selectedColor: const Color(0x00000000),
                      inkFor: (states) => states.isSelected ? colors.ink : colors.inkMuted,
                      padding: const EdgeInsets.symmetric(horizontal: KLayoutGrid.tight),
                      child: IntrinsicWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(item.label, maxLines: 1, softWrap: false, style: theme.typography.display),
                            AnimatedContainer(
                              duration: KMotion.of(context).fast,
                              height: KSpace.s4,
                              color: i == _shown ? colors.ink : const Color(0x00000000),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: PageView(
            controller: _pages,
            onPageChanged: (i) => _show(i, move: false),
            children: [
              for (final item in widget.items) Semantics(role: SemanticsRole.tabPanel, child: Builder(builder: item.builder)),
            ],
          ),
        ),
      ],
    );
  }
}

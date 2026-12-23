import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import 'list_row.dart';

/// A list of [KListRow]s under a screen's header, spaced according to the grid.
/// This is the only place list rows get their spacing, so no screen adds its
/// own dividers or padding.
///
/// Color-filled rows are tiles: a gutter apart, with a margin from the window
/// edges and from the header above the first and below the last, so the block
/// is framed evenly on every side. Plain rows are divided: a hairline under the
/// header, and each row's own at its bottom.
///
/// Builds rows lazily as they scroll into view, like [ListView.builder].
/// [shrinkWrap] lays them out in a column of their natural height instead, for
/// a short list inside another layout.
///
/// {@category Layout}
class KList extends StatelessWidget {
  const KList({
    required this.itemCount,
    required this.itemBuilder,
    this.lead,
    this.shrinkWrap = false,
    this.controller,
    super.key,
  });

  /// A list of [rows] built eagerly, for short lists.
  KList.of(List<KListRow> rows, {Widget? lead, bool shrinkWrap = false, ScrollController? controller, Key? key})
    : this(
        itemCount: rows.length,
        itemBuilder: (_, i) => rows[i],
        lead: lead,
        shrinkWrap: shrinkWrap,
        controller: controller,
        key: key,
      );

  final int itemCount;
  final KListRow Function(BuildContext context, int index) itemBuilder;
  final bool shrinkWrap;
  final ScrollController? controller;

  /// Content above the first row that scrolls with the rows, such as the
  /// heading of a window's content under its bar.
  final Widget? lead;

  @override
  Widget build(BuildContext context) {
    final grid = KLayoutGrid.of(context);
    bool tile(KListRow row) => row.swatch != null;

    Widget item(BuildContext context, int i) {
      final row = itemBuilder(context, i);
      if (!tile(row)) {
        // The rule under the header is the list's, above its first plain row.
        return i == 0
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [const KDivider(), row],
              )
            : row;
      }
      final after = i > 0 && tile(itemBuilder(context, i - 1));
      final last = i == itemCount - 1 || !tile(itemBuilder(context, i + 1));
      return Padding(
        padding: EdgeInsets.fromLTRB(
          grid.margin,
          after ? grid.gutter : grid.margin,
          grid.margin,
          last ? grid.margin : 0,
        ),
        child: row,
      );
    }

    final lead = this.lead;
    if (lead == null) {
      return ListView.builder(controller: controller, shrinkWrap: shrinkWrap, itemCount: itemCount, itemBuilder: item);
    }
    return ListView.builder(
      controller: controller,
      shrinkWrap: shrinkWrap,
      itemCount: itemCount + 1,
      itemBuilder: (context, i) => i == 0 ? lead : item(context, i - 1),
    );
  }
}

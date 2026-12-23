import 'package:flutter/widgets.dart';

import '../foundation/colors.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';
import 'grid.dart';
import 'middle_text.dart';
import 'tile.dart';

/// A small square file icon, for places where a file is a row, menu item or
/// sidebar entry rather than a tile: a thumbnail if there is one, otherwise its
/// kind's icon or its type's letters (`PDF`), on its [swatch] or the sunken
/// background. A file's tile ([KFileTile]) and its icon belong to the same
/// visual family.
///
/// Its size is twice the icon size it's set at, like [KAppIcon].
///
/// {@category Tiles}
class KFileIcon extends StatelessWidget {
  const KFileIcon({this.swatch, this.icon, this.type, this.image, super.key})
    : assert(icon != null || type != null || image != null, 'A file icon needs an icon, a type or a picture.');

  final KSwatchName? swatch;

  /// The file's kind as an icon: a folder, a note.
  final IconData? icon;

  /// The file type's letters, from its extension, e.g. `PDF`.
  final String? type;

  /// A thumbnail to show instead of the icon, e.g. an image's own content.
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final glyph = IconTheme.of(context).size ?? KlakuTheme.of(context).density.iconSize;
    final side = glyph * 2;
    Widget face(BuildContext context) {
      final theme = KlakuTheme.of(context);
      if (image case final image?) {
        return Image(image: image, width: side, height: side, fit: BoxFit.cover, excludeFromSemantics: true);
      }
      if (icon case final icon?) return Icon(icon, size: glyph, color: theme.colors.ink);
      return Text(
        type!,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: theme.typography.micro.copyWith(color: theme.colors.ink, fontWeight: FontWeight.w600),
      );
    }

    final body = SizedBox(
      width: side,
      height: side,
      child: Center(child: Builder(builder: face)),
    );
    return ClipRect(
      child: switch (swatch) {
        null => KTone.sunken(child: body),
        final swatch => KTone.swatch(swatch, child: body),
      },
    );
  }
}

enum _Kind { picture, text, folder, document }

/// A file as a tile, showing a preview of its contents rather than an icon for
/// its kind, as a desktop or folder shows files: a [KTile] laid out for the
/// file's kind.
///
/// - [KFileTile.picture]: the image fills the tile, with the name on a band at
///   the bottom that's legible over any image.
/// - [KFileTile.text]: the first lines under the title, with the file name at
///   the bottom; for notes.
/// - [KFileTile.folder]: icons for its contents, its name and its item count.
/// - [KFileTile.document]: a page with its type, name and details; for PDFs,
///   spreadsheets, etc.
///
/// A small tile only has room for an icon and a name. It supports press,
/// long-press, selection and checking like any tile ([KTile]); screen readers
/// announce its name.
///
/// {@category Tiles}
class KFileTile extends StatelessWidget implements KGridItem {
  /// An image: a photo or picture.
  const KFileTile.picture({
    required this.name,
    required ImageProvider this.image,
    this.size = KTileSize.medium,
    this.onPressed,
    this.onContextMenu,
    this.selected = false,
    this.checked,
    this.focusNode,
    this.semanticIdentifier,
    super.key,
  }) : _kind = _Kind.picture,
       swatch = KSwatchName.stone,
       title = null,
       excerpt = null,
       count = null,
       contents = const [],
       type = null,
       detail = null;

  /// A text file: a note, a plain text file.
  const KFileTile.text({
    required this.name,
    required String this.excerpt,
    this.title,
    this.swatch = KSwatchName.butter,
    this.size = KTileSize.medium,
    this.onPressed,
    this.onContextMenu,
    this.selected = false,
    this.checked,
    this.focusNode,
    this.semanticIdentifier,
    super.key,
  }) : _kind = _Kind.text,
       image = null,
       count = null,
       contents = const [],
       type = null,
       detail = null;

  /// A folder.
  const KFileTile.folder({
    required this.name,
    this.count,
    this.contents = const [],
    this.swatch = KSwatchName.sky,
    this.size = KTileSize.medium,
    this.onPressed,
    this.onContextMenu,
    this.selected = false,
    this.checked,
    this.focusNode,
    this.semanticIdentifier,
    super.key,
  }) : _kind = _Kind.folder,
       image = null,
       title = null,
       excerpt = null,
       type = null,
       detail = null;

  /// A document with pages: a PDF, a spreadsheet, a letter.
  const KFileTile.document({
    required this.name,
    required String this.type,
    this.detail,
    this.swatch = KSwatchName.stone,
    this.size = KTileSize.medium,
    this.onPressed,
    this.onContextMenu,
    this.selected = false,
    this.checked,
    this.focusNode,
    this.semanticIdentifier,
    super.key,
  }) : _kind = _Kind.document,
       image = null,
       title = null,
       excerpt = null,
       count = null,
       contents = const [];

  final _Kind _kind;

  /// The file or note name as the user named it.
  final String name;

  final KSwatchName swatch;
  final KTileSize size;

  @override
  int get columnSpan => size.columns;

  @override
  int get rowSpan => size.rows;

  /// The image, for picture tiles.
  final ImageProvider? image;

  /// A text file's title, shown above its first lines. Only [name] is shown
  /// when null.
  final String? title;

  /// A text file's first lines.
  final String? excerpt;

  /// The number of items in a folder.
  final int? count;

  /// Icons for the first few items in a folder.
  final List<KFileIcon> contents;

  /// A document type's letters, e.g. `PDF`.
  final String? type;

  /// A document's details beyond its name, e.g. `3 pages · 28 Nov`.
  final String? detail;

  final VoidCallback? onPressed;

  /// Called on right-click or long-press, with the position in global
  /// coordinates.
  final ValueChanged<Offset>? onContextMenu;

  final bool selected;

  /// See [KTile.checked].
  final bool? checked;

  final FocusNode? focusNode;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  /// The maximum number of a folder's [contents] shown.
  static const shownContents = 6;

  @override
  Widget build(BuildContext context) {
    final small = size == KTileSize.small;
    return KTile(
      swatch: swatch,
      size: size,
      label: count == null ? name : '$name, $count',
      padding: _kind == _Kind.picture ? EdgeInsets.zero : EdgeInsets.all(small ? KSpace.s8 : KSpace.s12),
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      selected: selected,
      checked: checked,
      focusNode: focusNode,
      semanticIdentifier: semanticIdentifier,
      child: Builder(builder: (context) => small && _kind != _Kind.picture ? _small(context) : _face(context)),
    );
  }

  IconData get _glyph => switch (_kind) {
    _Kind.folder => KIcons.folder,
    _Kind.text => KIcons.stickyNote,
    _Kind.picture => KIcons.image,
    _Kind.document => KIcons.fileText,
  };

  /// The small tile layout: an icon at the top start and the name at the
  /// bottom, like a small app tile.
  Widget _small(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return Stack(
      children: [
        PositionedDirectional(top: 0, start: 0, child: Icon(_glyph, size: KAppTile.iconSizeFor(KTileSize.small))),
        PositionedDirectional(
          start: 0,
          end: 0,
          bottom: 0,
          child: _name(theme, style: KAppTile.smallName(theme.typography).copyWith(color: theme.colors.ink)),
        ),
      ],
    );
  }

  /// The name, truncated in the middle when long so its end stays visible.
  Widget _name(KlakuThemeData theme, {TextStyle? style}) =>
      KMiddleText(name, style: style ?? theme.typography.label.copyWith(color: theme.colors.ink));

  Widget _face(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;
    switch (_kind) {
      case _Kind.picture:
        return Stack(
          fit: StackFit.expand,
          children: [
            Image(image: image!, fit: BoxFit.cover, excludeFromSemantics: true),
            // A band of the inverse ground: the name reads on any picture.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: KTone.inverse(
                child: Builder(
                  builder: (context) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: KSpace.s12, vertical: KSpace.s4),
                    child: _name(KlakuTheme.of(context)),
                  ),
                ),
              ),
            ),
          ],
        );
      case _Kind.text:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title ?? name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.strong.copyWith(color: colors.ink),
            ),
            const SizedBox(height: KSpace.s4),
            Expanded(
              child: ClipRect(
                child: Text(
                  excerpt!,
                  overflow: TextOverflow.fade,
                  style: typography.bodySmall.copyWith(color: colors.ink),
                ),
              ),
            ),
            if (title != null) ...[
              const SizedBox(height: KSpace.s4),
              _name(theme, style: typography.caption.copyWith(color: colors.inkMuted)),
            ],
          ],
        );
      case _Kind.folder:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (contents.isEmpty)
              Icon(KIcons.folder, size: KAppTile.iconSizeFor(size))
            else
              IconTheme.merge(
                data: const IconThemeData(size: KSpace.s12),
                child: Wrap(spacing: KSpace.s4, runSpacing: KSpace.s4, children: contents.take(shownContents).toList()),
              ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: _name(theme, style: typography.strong.copyWith(color: colors.ink)),
                ),
                if (count case final count?) ...[
                  const SizedBox(width: KSpace.s8),
                  Text('$count', style: typography.title.copyWith(color: colors.ink, height: 1)),
                ],
              ],
            ),
          ],
        );
      case _Kind.document:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // A page: the raised ground, its type at its foot.
            KTone.raised(
              child: Builder(
                builder: (context) => Container(
                  width: KSpace.s32,
                  height: KSpace.s40,
                  alignment: Alignment.bottomCenter,
                  padding: const EdgeInsets.only(bottom: KSpace.s4),
                  child: Text(
                    type!,
                    maxLines: 1,
                    style: typography.micro.copyWith(
                      color: KlakuTheme.of(context).colors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const Spacer(),
            _name(theme, style: typography.strong.copyWith(color: colors.ink)),
            if (detail case final detail?)
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(color: colors.inkMuted),
              ),
          ],
        );
    }
  }
}

import 'package:flutter/widgets.dart';

import '../foundation/colors.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';
import 'grid.dart';
import 'middle_text.dart';
import 'tile.dart';

/// A file's mark, small and square, for where the file is a row, a menu
/// item or a sidebar's line rather than a tile: a picture of it where
/// there is one, or its kind's icon, or its type's letters (`PDF`), on its
/// [swatch] or the sunken ground. The same file's tile ([KFileTile]) and
/// its mark are one family.
///
/// Its side is twice the icon size it is set at, as [KAppIcon]'s is.
class KFileIcon extends StatelessWidget {
  const KFileIcon({this.swatch, this.icon, this.type, this.image, super.key})
    : assert(icon != null || type != null || image != null, 'A file icon needs an icon, a type or a picture.');

  final KSwatchName? swatch;

  /// What kind of file it is: a folder, a note.
  final IconData? icon;

  /// The type's letters, as its name ends: `PDF`.
  final String? type;

  /// A picture of it, in place of the icon: an image's own.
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

/// A file as a tile, showing what is in it rather than an icon for its
/// kind, as a desktop or a folder shows its files: a [KTile] laid out for
/// the kind of file it is.
///
/// - [KFileTile.picture]: the picture fills it, its name on a band at its
///   foot, which reads whatever the picture is.
/// - [KFileTile.text]: its first lines, under its title, its file name at
///   its foot: a note.
/// - [KFileTile.folder]: marks of what is in it, its name and how many.
/// - [KFileTile.document]: a page with its type, its name and what it is:
///   a PDF, a sheet.
///
/// A small tile has room for a mark and a name alone. Pressed, held, chosen
/// and ticked as any tile is ([KTile]); a screen reader hears its name.
class KFileTile extends StatelessWidget implements KGridItem {
  /// A picture: a photo, an image.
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

  /// Words: a note, a text.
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

  /// A document of pages: a PDF, a sheet, a letter.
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

  /// Its name, as a person named it: a file's name, or a note's.
  final String name;

  final KSwatchName swatch;
  final KTileSize size;

  @override
  int get columnSpan => size.columns;

  @override
  int get rowSpan => size.rows;

  /// A picture's.
  final ImageProvider? image;

  /// A text's title, over its first lines; its [name] alone when null.
  final String? title;

  /// A text's first lines.
  final String? excerpt;

  /// How many things a folder holds.
  final int? count;

  /// Marks of the first things a folder holds, a few.
  final List<KFileIcon> contents;

  /// A document's type's letters: `PDF`.
  final String? type;

  /// What a document is beyond its name: `3 pages · 28 Nov`.
  final String? detail;

  final VoidCallback? onPressed;

  /// A right click or long press; where, in global coordinates.
  final ValueChanged<Offset>? onContextMenu;

  final bool selected;

  /// See [KTile.checked].
  final bool? checked;

  final FocusNode? focusNode;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  /// How many of a folder's [contents] it shows.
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

  /// A mark at its top start and its name at its foot, as a small app tile.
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

  /// Its name, cut in the middle where it is long, so its end shows.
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

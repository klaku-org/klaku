import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// Every component, in every state that draws differently, on one sheet per
/// brightness and density. A change to how anything looks shows here first:
/// `flutter test --update-goldens` and look at the diff.
void main() {
  for (final (name, mode, density, direction) in [
    ('light', KThemeMode.light, KDensity.compact, TextDirection.ltr),
    ('dark', KThemeMode.dark, KDensity.compact, TextDirection.ltr),
    ('touch', KThemeMode.light, KDensity.comfortable, TextDirection.ltr),
    // Right to left, as Arabic or Hebrew set it: everything mirrored.
    ('rtl', KThemeMode.light, KDensity.compact, TextDirection.rtl),
  ]) {
    testWidgets('specimen, $name', (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final menu = MenuController();
      await tester.pumpWidget(
        KApp(
          themeMode: mode,
          density: density,
          home: Directionality(
            textDirection: direction,
            child: _Specimen(menu: menu),
          ),
        ),
      );
      menu.open();
      await tester.pumpAndSettle();
      await expectLater(find.byType(KApp), matchesGoldenFile('goldens/specimen_$name.png'));
    });
  }

  // A start at rest and being arranged, on a phone: the holes, the cells
  // showing, the picked tile's corners, a tile held over another.
  for (final (name, mode) in [('light', KThemeMode.light), ('dark', KThemeMode.dark)]) {
    testWidgets('tile board, $name', (tester) async {
      await tester.binding.setSurfaceSize(const Size(3 * 380, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final arranging = KTileBoardController()..edit('Phone');
      final held = KTileBoardController();
      Widget board(KTileBoardController controller) => Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: 348,
          child: KTileBoard(
            controller: controller,
            layoutOf: (_) => _start,
            onArranged: (_) {},
            onRemove: (_) {},
            onResize: (_, _) {},
            tileBuilder: _startTile,
          ),
        ),
      );
      await tester.pumpWidget(
        KApp(
          themeMode: mode,
          density: KDensity.comfortable,
          home: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [board(KTileBoardController()), board(arranging), board(held)],
          ),
        ),
      );
      final gesture = await tester.startGesture(tester.getCenter(find.widgetWithText(KAppTile, 'Camera').last));
      await tester.pump(KTileBoard.hold + const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(-89 - 30, -60));
      await tester.pump(KTileBoard.settle);
      await tester.pumpAndSettle();
      await expectLater(find.byType(KApp), matchesGoldenFile('goldens/tile_board_$name.png'));
      await gesture.up();
    });
  }

  // A picture behind a phone's screen, across its pages: at the first, half
  // way, and the last; words at the top and foot over the veil, a tile on
  // its own fill between.
  for (final (name, mode) in [('light', KThemeMode.light), ('dark', KThemeMode.dark)]) {
    testWidgets('wallpaper, $name', (tester) async {
      await tester.binding.setSurfaceSize(const Size(3 * 360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final picture = MemoryImage(File('widgetbook/assets/wallpaper.png').readAsBytesSync());
      Widget phone(double position) => SizedBox(
        width: 360,
        child: KWallpaper(
          image: picture,
          position: position,
          child: Builder(
            builder: (context) {
              final theme = KlakuTheme.of(context);
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('10:39', style: theme.typography.display.copyWith(color: theme.colors.ink)),
                    Text('thursday 17 december', style: theme.typography.title.copyWith(color: theme.colors.ink)),
                    const Spacer(),
                    SizedBox.square(
                      dimension: 120,
                      child: KAppTile(
                        label: 'Camera',
                        swatch: KSwatchName.stone,
                        icon: KIcons.camera,
                        onPressed: () {},
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text('search', style: theme.typography.body.copyWith(color: theme.colors.inkMuted)),
                  ],
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpWidget(
        KApp(
          themeMode: mode,
          density: KDensity.comfortable,
          home: Row(children: [phone(0), phone(0.5), phone(1)]),
        ),
      );
      await tester.runAsync(() => precacheImage(picture, tester.element(find.byType(KWallpaper).first)));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KApp), matchesGoldenFile('goldens/wallpaper_$name.png'));
    });
  }
}

final _start = KTileLayout(4, {
  'Phone': const KTilePlace(KTileSize.medium, 0, 0),
  'Messages': const KTilePlace(KTileSize.small, 2, 0),
  'Camera': const KTilePlace(KTileSize.small, 3, 1),
  'Photos': const KTilePlace(KTileSize.small, 0, 2),
  'Notes': const KTilePlace(KTileSize.small, 2, 2),
  'Music': const KTilePlace(KTileSize.wide, 0, 3),
});

Widget _startTile(BuildContext context, String id) {
  final (icon, swatch) = switch (id) {
    'Phone' => (KIcons.phone, KSwatchName.stone),
    'Messages' => (KIcons.messageSquare, KSwatchName.sky),
    'Camera' => (KIcons.camera, KSwatchName.lilac),
    'Photos' => (KIcons.image, KSwatchName.rose),
    'Notes' => (KIcons.stickyNote, KSwatchName.butter),
    _ => (KIcons.music, KSwatchName.graphite),
  };
  return KAppTile(label: id, icon: icon, size: _start.places[id]!.size, swatch: swatch, onPressed: () {});
}

class _Specimen extends StatelessWidget {
  const _Specimen({required this.menu});

  final MenuController menu;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    const gap = SizedBox(width: KSpace.s12, height: KSpace.s12);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 360,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: KSpace.s16),
              KPageTitle(
                title: 'notes',
                actions: [
                  KIconButton(icon: KIcons.search, tooltip: 'Search', onPressed: _none),
                  KIconButton(icon: KIcons.ellipsis, tooltip: 'Menu', onPressed: _none),
                  KIconButton(icon: KIcons.x, tooltip: 'Close', onPressed: _none),
                ],
              ),
              KList.of(shrinkWrap: true, [
                KListRow(
                  swatch: KSwatchName.butter,
                  title: const Text('Groceries'),
                  subtitle: KTimeAgo(
                    clock.now().subtract(const Duration(minutes: 5)),
                    builder: (_, ago) => Text('$ago · Oat milk, lemons, sourdough, coffee beans'),
                  ),
                  onPressed: () {},
                ),
                KListRow(
                  accent: theme.swatches[KSwatchName.lilac].mark,
                  title: const Text('Ideas for the site'),
                  subtitle: KTimeAgo(
                    clock.now().subtract(const Duration(days: 3)),
                    builder: (_, ago) => Text('$ago · A page per app, the demo above the fold'),
                  ),
                  selected: true,
                  onPressed: () {},
                ),
                KListRow(
                  title: const Text('Start at login'),
                  subtitle: const Text('Reopens what was open'),
                  trailing: KSwitch(value: true, onChanged: (_) {}),
                  onPressed: () {},
                ),
              ]),
              const KSectionLabel('Appearance'),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: KLayoutGrid.of(context).margin),
                child: KSwatchPicker<KSwatch>(
                  values: theme.swatches.all,
                  selected: theme.swatches[KSwatchName.sage],
                  onSelected: (_) {},
                  colorOf: (s) => s.paper,
                  labelOf: (s) => s.name.name,
                  checkColorOf: (s) => s.ink,
                ),
              ),
              const Spacer(),
              KCommandBar(
                children: [
                  KCommandButton(icon: KIcons.plus, label: 'new', onPressed: () {}),
                  KCommandButton(icon: KIcons.search, label: 'search', onPressed: () {}),
                  KMenuAnchor(
                    controller: menu,
                    alignEnd: true,
                    items: [
                      KMenuSection(
                        child: Text('Colour', style: theme.typography.caption.copyWith(color: theme.colors.inkMuted)),
                      ),
                      const KMenuDivider(),
                      KMenuItem(label: 'Notes list', icon: KIcons.list, onPressed: () {}),
                      KMenuItem(
                        label: 'Settings…',
                        icon: KIcons.settings2,
                        shortcut: const SingleActivator(LogicalKeyboardKey.comma, control: true),
                        onPressed: () {},
                      ),
                      KMenuItem(label: 'Delete note', icon: KIcons.trash2, danger: true, onPressed: () {}),
                    ],
                    builder: (context, controller, _) =>
                        KCommandButton(icon: KIcons.ellipsis, label: 'more', selected: true, onPressed: () {}),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(width: 1, color: theme.colors.rule),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(KSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Groceries', style: theme.typography.title),
                Text('A headline', style: theme.typography.headline),
                Text('Body text that reads at length, set in Hanken Grotesk.', style: theme.typography.body),
                Text(
                  'Secondary text, smaller.',
                  style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted),
                ),
                gap,
                Wrap(
                  spacing: KSpace.s8,
                  runSpacing: KSpace.s8,
                  children: [
                    KButton(label: 'Use this folder', variant: KButtonVariant.primary, onPressed: () {}),
                    KButton(label: 'Browse…', onPressed: () {}),
                    KButton(label: 'Cancel', variant: KButtonVariant.ghost, onPressed: () {}),
                    KButton(label: 'Delete', variant: KButtonVariant.danger, icon: KIcons.trash2, onPressed: () {}),
                    const KButton(label: 'Disabled', onPressed: null),
                  ],
                ),
                gap,
                Row(
                  children: [
                    KIconButton(icon: KIcons.plus, tooltip: 'New', onPressed: () {}),
                    KIconButton(icon: KIcons.ellipsis, tooltip: 'Menu', selected: true, onPressed: () {}),
                    KIconButton(icon: KIcons.x, tooltip: 'Close', onPressed: () {}),
                    gap,
                    KCaptionButton(caption: KCaption.minimize, onPressed: () {}),
                    KCaptionButton(caption: KCaption.close, onPressed: () {}),
                    gap,
                    KCheckbox(value: false, label: 'Off', onChanged: (_) {}),
                    gap,
                    KCheckbox(value: true, label: 'On', onChanged: (_) {}),
                    gap,
                    KSwitch(value: false, onChanged: (_) {}),
                    gap,
                    KSwitch(value: true, onChanged: (_) {}),
                  ],
                ),
                gap,
                KSegmented<int>(
                  segments: const [
                    KSegment(value: 0, label: 'Small'),
                    KSegment(value: 1, label: 'Medium'),
                    KSegment(value: 2, label: 'Large'),
                  ],
                  selected: 1,
                  onChanged: (_) {},
                ),
                gap,
                const SizedBox(
                  width: 320,
                  child: KTextField(placeholder: 'Search', leading: Icon(KIcons.search)),
                ),
                gap,
                SizedBox(
                  width: 320,
                  child: KTextField(controller: TextEditingController(text: '~/Notes')),
                ),
                gap,
                const SizedBox(
                  width: 320,
                  child: KTextField(placeholder: 'Folder', errorText: 'Could not use that folder.'),
                ),
                gap,
                const SizedBox(
                  width: 420,
                  child: KDialog(
                    title: 'Delete this note?',
                    body: Text('It goes from this computer and cannot be brought back.'),
                    actions: [
                      KButton(label: 'Keep', onPressed: _none),
                      KButton(label: 'Delete', variant: KButtonVariant.danger, onPressed: _none),
                    ],
                  ),
                ),
                gap,
                SizedBox(
                  width: 320,
                  child: KGrid(
                    children: [
                      KAppTile(
                        label: 'Calendar',
                        swatch: KSwatchName.sage,
                        onPressed: _none,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('10:30', style: theme.typography.label),
                            Text('Dentist', style: theme.typography.headline),
                          ],
                        ),
                      ),
                      KAppTile(
                        label: 'Messages',
                        icon: KIcons.messageSquare,
                        count: 2,
                        size: KTileSize.small,
                        swatch: KSwatchName.sky,
                        onPressed: _none,
                      ),
                      KAppTile(
                        label: 'Phone',
                        icon: KIcons.phone,
                        size: KTileSize.small,
                        swatch: KSwatchName.stone,
                        onPressed: _none,
                      ),
                      KAppTile(
                        label: 'Camera',
                        icon: KIcons.camera,
                        size: KTileSize.small,
                        swatch: KSwatchName.lilac,
                        selected: true,
                        onPressed: _none,
                      ),
                      KAppTile(
                        label: 'Terminal',
                        icon: KIcons.squareTerminal,
                        size: KTileSize.small,
                        swatch: KSwatchName.graphite,
                        onPressed: _none,
                      ),
                    ],
                  ),
                ),
                gap,
                SizedBox(
                  width: 320,
                  child: KKeys(
                    columns: 4,
                    rowHeight: KSpace.s48,
                    rows: [
                      [
                        for (final k in ['a', 'b'])
                          KKey(
                            label: k,
                            onPressed: _none,
                            child: Text(k, style: theme.typography.title),
                          ),
                        KKey(
                          label: 'Shift',
                          kind: KKeyKind.tinted,
                          onPressed: _none,
                          child: const Icon(KIcons.arrowBigUp),
                        ),
                        KKey(
                          label: 'Enter',
                          kind: KKeyKind.primary,
                          onPressed: _none,
                          child: const Icon(KIcons.cornerDownLeft),
                        ),
                      ],
                      [
                        const KKey.gap(),
                        KKey(
                          label: 'Space',
                          span: 2,
                          onPressed: _none,
                          child: Text('space', style: theme.typography.label),
                        ),
                        KKey(
                          label: 'Backspace',
                          kind: KKeyKind.function,
                          onPressed: _none,
                          child: const Icon(KIcons.delete),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

void _none() {}

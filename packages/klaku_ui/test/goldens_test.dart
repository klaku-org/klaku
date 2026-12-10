import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// Every component, in every state that draws differently, on one sheet per
/// brightness and density. A change to how anything looks shows here first:
/// `flutter test --update-goldens` and look at the diff.
void main() {
  for (final (name, mode, density) in [
    ('light', KThemeMode.light, KDensity.compact),
    ('dark', KThemeMode.dark, KDensity.compact),
    ('touch', KThemeMode.light, KDensity.comfortable),
  ]) {
    testWidgets('specimen, $name', (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final menu = MenuController();
      await tester.pumpWidget(KlakuApp(themeMode: mode, density: density, home: _Specimen(menu: menu)));
      menu.open();
      await tester.pumpAndSettle();
      await expectLater(find.byType(KlakuApp), matchesGoldenFile('goldens/specimen_$name.png'));
    });
  }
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
              KPageTitle(title: 'notes', meta: '12', actions: [
                KIconButton(icon: KIcons.search, tooltip: 'Search', onPressed: _none),
                KIconButton(icon: KIcons.ellipsis, tooltip: 'Menu', onPressed: _none),
                KIconButton(icon: KIcons.x, tooltip: 'Close', onPressed: _none),
              ]),
              KList.of(shrinkWrap: true, [
              KListRow(
                swatch: theme.swatches[KSwatchName.butter],
                title: const Text('Groceries'),
                subtitle: KTimeAgo(clock.now().subtract(const Duration(minutes: 5)), builder: (_, ago) => Text('$ago · Oat milk, lemons, sourdough, coffee beans')),
                onPressed: () {},
              ),
              KListRow(
                accent: theme.swatches[KSwatchName.lilac].mark,
                title: const Text('Ideas for the site'),
                subtitle: KTimeAgo(clock.now().subtract(const Duration(days: 3)), builder: (_, ago) => Text('$ago · A page per app, the demo above the fold')),
                selected: true,
                onPressed: () {},
              ),
              KListRow(title: const Text('Start at login'), subtitle: const Text('Reopens what was open'), trailing: KSwitch(value: true, onChanged: (_) {}), onPressed: () {}),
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
                      KMenuSection(child: Text('Colour', style: theme.typography.caption.copyWith(color: theme.colors.inkMuted))),
                      const KMenuDivider(),
                      KMenuItem(label: 'Notes list', icon: KIcons.list, onPressed: () {}),
                      KMenuItem(label: 'Settings…', icon: KIcons.settings2, shortcut: 'Ctrl ,', onPressed: () {}),
                      KMenuItem(label: 'Delete note', icon: KIcons.trash2, danger: true, onPressed: () {}),
                    ],
                    builder: (context, controller, _) => KCommandButton(icon: KIcons.ellipsis, label: 'more', selected: true, onPressed: () {}),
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
                Text('Secondary text, smaller.', style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted)),
                gap,
                Wrap(spacing: KSpace.s8, runSpacing: KSpace.s8, children: [
                  KButton(label: 'Use this folder', variant: KButtonVariant.primary, onPressed: () {}),
                  KButton(label: 'Browse…', onPressed: () {}),
                  KButton(label: 'Cancel', variant: KButtonVariant.ghost, onPressed: () {}),
                  KButton(label: 'Delete', variant: KButtonVariant.danger, icon: KIcons.trash2, onPressed: () {}),
                  const KButton(label: 'Disabled', onPressed: null),
                ]),
                gap,
                Row(children: [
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
                ]),
                gap,
                KSegmented<int>(
                  segments: const [KSegment(value: 0, label: 'Small'), KSegment(value: 1, label: 'Medium'), KSegment(value: 2, label: 'Large')],
                  selected: 1,
                  onChanged: (_) {},
                ),
                gap,
                const SizedBox(width: 320, child: KTextField(placeholder: 'Search', leading: Icon(KIcons.search))),
                gap,
                SizedBox(width: 320, child: KTextField(controller: TextEditingController(text: '~/Notes'))),
                gap,
                const SizedBox(width: 320, child: KTextField(placeholder: 'Folder', errorText: 'Could not use that folder.')),
                gap,
                const SizedBox(
                  width: 420,
                  child: KDialog(
                    title: 'Delete this note?',
                    body: Text('It goes from this computer and cannot be brought back.'),
                    actions: [KButton(label: 'Keep', onPressed: _none), KButton(label: 'Delete', variant: KButtonVariant.danger, onPressed: _none)],
                  ),
                ),
                gap,
                SizedBox(
                  width: 320,
                  child: KGrid(
                    children: [
                      KAppTile(
                        label: 'Calendar',
                        swatch: theme.swatches[KSwatchName.sage],
                        onPressed: _none,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [Text('10:30', style: theme.typography.label), Text('Dentist', style: theme.typography.headline)],
                        ),
                      ),
                      KAppTile(label: 'Messages', icon: KIcons.messageSquare, count: 2, size: KTileSize.small, swatch: theme.swatches[KSwatchName.sky], onPressed: _none),
                      KAppTile(label: 'Phone', icon: KIcons.phone, size: KTileSize.small, swatch: theme.swatches[KSwatchName.stone], onPressed: _none),
                      KAppTile(label: 'Camera', icon: KIcons.camera, size: KTileSize.small, swatch: theme.swatches[KSwatchName.lilac], selected: true, onPressed: _none),
                      KAppTile(label: 'Terminal', icon: KIcons.squareTerminal, size: KTileSize.small, swatch: theme.swatches[KSwatchName.graphite], onPressed: _none),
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

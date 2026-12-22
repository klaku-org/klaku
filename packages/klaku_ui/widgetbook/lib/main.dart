import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';
import 'package:widgetbook/widgetbook.dart';

import 'apps/calculator.dart';
import 'apps/connect.dart';
import 'apps/desktop.dart';
import 'apps/files.dart';
import 'apps/frame.dart';
import 'apps/keyboard.dart';
import 'klaku_addon.dart';

/// The design system's Widgetbook: every component in every state, plus each
/// app's screens, each drawn in a [KApp] with the theme, contrast, density,
/// accent, language, direction and text size chosen in the toolbar
/// ([KlakuAddon]).
void main() => runApp(const KlakuWidgetbook());

class KlakuWidgetbook extends StatelessWidget {
  const KlakuWidgetbook({this.initialRoute = '/', super.key});

  /// The use case to open first, by its path, as in a link to it.
  final String initialRoute;

  @override
  Widget build(BuildContext context) => Widgetbook(
    initialRoute: initialRoute,
    // The app is the KApp the Klaku add-on draws each use case in.
    appBuilder: (context, child) => child,
    addons: [KlakuAddon(), TextScaleAddon(min: 1, max: 2, divisions: 4)],
    directories: [
      WidgetbookCategory(
        name: 'Foundations',
        children: [
          _all('Grid', const _Grid()),
          _all('Colour', const _Colours()),
          _all('Type', const _Type()),
          _all('Icons', const _Icons()),
        ],
      ),
      WidgetbookCategory(
        name: 'Components',
        children: [
          _all('Buttons', const _Buttons()),
          _all('Toggles', const _Toggles()),
          _all('Fields', const _Fields()),
          _all('Inputs', const _Inputs()),
          _all('Lists', const _Lists()),
          _all('Tiles', const _Tiles()),
          _all('Pivots', const _Pivots()),
          _all('Menus', const _Menus()),
          _all('Dialogs', const _Dialogs()),
          _all('Feedback', const _Feedback()),
          _all('Containers', const _Containers()),
          WidgetbookComponent(
            name: 'KEmojiPicker',
            useCases: [
              WidgetbookUseCase(name: 'every emoji and a field to open them', builder: (_) => _page(const _Emoji())),
            ],
          ),
          WidgetbookComponent(
            name: 'KQrCode',
            useCases: [
              WidgetbookUseCase(
                name: 'an invitation',
                builder: (_) => _page(
                  const Center(
                    child: SizedBox(
                      width: 240,
                      child: KQrCode(
                        data: 'C72P2SCDMEF2AG7CACQIIT4ZAJOCDGSFTFS6OIQLM2V4JQGRSMYQ',
                        semanticLabel: 'Invitation',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          WidgetbookComponent(
            name: 'KToday',
            useCases: [WidgetbookUseCase(name: 'now', builder: (_) => _page(const KToday()))],
          ),
          WidgetbookComponent(
            name: 'KWallpaper',
            useCases: [
              WidgetbookUseCase(name: 'a picture behind pages', builder: (_) => framed(phone, const _Wallpaper())),
            ],
          ),
        ],
      ),
      WidgetbookCategory(
        name: 'Files and places',
        children: [
          WidgetbookComponent(
            name: 'KTrail',
            useCases: [
              WidgetbookUseCase(name: 'a folder in folders', builder: _trail),
              WidgetbookUseCase(name: 'ending in the place itself', builder: _trailHere),
            ],
          ),
          WidgetbookComponent(
            name: 'KSidebar',
            useCases: [
              WidgetbookUseCase(name: 'places', builder: _sidebar),
              WidgetbookUseCase(
                name: 'a window with one line of chrome',
                builder: (_) => framed(const Size(1024, 680), const _SidebarWindow()),
              ),
            ],
          ),
          WidgetbookComponent(
            name: 'AppScreen',
            useCases: [WidgetbookUseCase(name: 'by input and width', builder: _appScreen)],
          ),
          WidgetbookComponent(
            name: 'KFileTile',
            useCases: [WidgetbookUseCase(name: 'each kind', builder: _fileTile)],
          ),
          WidgetbookComponent(
            name: 'KTable',
            useCases: [WidgetbookUseCase(name: 'the files of a folder', builder: _table)],
          ),
          WidgetbookComponent(
            name: 'KTileBoard',
            useCases: [
              WidgetbookUseCase(name: 'arranged and an empty cell held', builder: (_) => _page(const _Board())),
            ],
          ),
          WidgetbookComponent(
            name: 'Together',
            useCases: [
              WidgetbookUseCase(name: 'choosing and dragging and a sheet', builder: (_) => _page(const _Files())),
            ],
          ),
        ],
      ),
      // Each app's screens, drawn by its views from values alone.
      WidgetbookCategory(name: 'Apps', children: [calculator, connect, desktop, files, keyboard]),
    ],
  );
}

/// A component with all its states on one page.
WidgetbookComponent _all(String name, Widget page) => WidgetbookComponent(
  name: name,
  useCases: [WidgetbookUseCase(name: 'every state', builder: (_) => _page(page))],
);

/// Shows a use case on a scrolling page, inset by the grid's margins.
Widget _page(Widget child) => Builder(
  builder: (context) => ListView(
    padding: EdgeInsets.fromLTRB(
      KLayoutGrid.of(context).margin,
      KSpace.s16,
      KLayoutGrid.of(context).margin,
      KSpace.s32,
    ),
    children: [child],
  ),
);

/// An image for tiles, a field under a sky, drawn in code since the Widgetbook
/// ships no images of its own.
const _picture = _Field();

class _Field extends ImageProvider<_Field> {
  const _Field();

  @override
  Future<_Field> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_Field key, ImageDecoderCallback decode) => OneFrameImageStreamCompleter(_draw());

  static Future<ImageInfo> _draw() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    // klaku: a picture's own colours, not the design system's.
    canvas.drawRect(const Rect.fromLTWH(0, 0, 160, 160), Paint()..color = const Color(0xFFD3E4C8));
    canvas.drawRect(const Rect.fromLTWH(0, 96, 160, 64), Paint()..color = const Color(0xFF8FB07A));
    return ImageInfo(image: await recorder.endRecording().toImage(160, 160));
  }
}

Widget _trail(BuildContext context) {
  final depth = context.knobs.int.slider(label: 'places above', initialValue: 2, min: 0, max: 5);
  final menus = context.knobs.boolean(label: 'chevrons open menus', initialValue: true);
  final title = context.knobs.string(label: 'title', initialValue: 'Lisbon');
  const names = ['Home', 'Documents', 'Desktop', 'Trips', 'A folder with a long name'];
  KMenuItem folder(String name) => KMenuItem(label: name, icon: KIcons.folder, onPressed: () {});
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      KPageTitle(
        title: title,
        trail: [
          for (final name in names.take(depth))
            KCrumb(label: name, onPressed: () {}, items: menus ? [folder('Porto 2024'), folder('Skye')] : null),
        ],
      ),
      const Expanded(child: SizedBox()),
    ],
  );
}

Widget _sidebar(BuildContext context) {
  final width = context.knobs.double.slider(label: 'width', initialValue: 220, min: 48, max: 320);
  final current = context.knobs.object.dropdown(
    label: 'where the window is',
    options: const ['Desktop', 'Documents', 'Downloads', 'Trips'],
    initialOption: 'Desktop',
  );
  KSidebarItem place(String name, IconData icon, {Widget? trailing}) =>
      KSidebarItem(label: name, icon: icon, selected: name == current, trailing: trailing, onPressed: () {});
  return Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        width: width,
        child: KSidebar(
          label: 'Places',
          sections: [
            KSidebarSection(
              items: [
                place('Desktop', KIcons.layoutGrid, trailing: const Text('9')),
                place('Documents', KIcons.fileText),
                place('Downloads', KIcons.download),
              ],
            ),
            KSidebarSection(title: 'kept', items: [place('Trips', KIcons.folder)]),
            KSidebarSection(
              title: 'devices',
              items: [
                place(
                  'Sandisk 32 GB',
                  KIcons.usb,
                  trailing: KIconButton(icon: KIcons.eject, tooltip: 'Eject', onPressed: () {}),
                ),
              ],
            ),
          ],
        ),
      ),
      const Expanded(child: SizedBox()),
    ],
  );
}

Widget _trailHere(BuildContext context) {
  final depth = context.knobs.int.slider(label: 'places above', initialValue: 2, min: 0, max: 5);
  final width = context.knobs.double.slider(label: 'width', initialValue: 480, min: 120, max: 720);
  const names = ['Home', 'Documents', 'Desktop', 'Trips', 'A folder with a long name'];
  return Align(
    alignment: Alignment.topLeft,
    child: Padding(
      padding: const EdgeInsets.all(KSpace.s16),
      child: SizedBox(
        width: width,
        child: KTrail(
          here: 'Lisbon',
          crumbs: [for (final name in names.take(depth)) KCrumb(label: name, onPressed: () {})],
        ),
      ),
    ),
  );
}

/// A window with a sidebar: one line of chrome across the top (the sidebar
/// header and the page bar), the title scrolling with the table it heads, and
/// the sidebar closed with its toggle.
class _SidebarWindow extends StatefulWidget {
  const _SidebarWindow();

  @override
  State<_SidebarWindow> createState() => _SidebarWindowState();
}

class _SidebarWindowState extends State<_SidebarWindow> {
  @override
  Widget build(BuildContext context) {
    const rows = [
      ('Lisbon', 'Folder', '1 week ago'),
      ('Packing.md', 'Note', '3 hours ago'),
      ('Tickets.pdf', 'PDF', '2 weeks ago'),
      ('Harbour.jpg', 'Picture', '2 weeks ago'),
      ('Itinerary.md', 'Note', 'Yesterday'),
    ];
    return AppScreen(
      title: 'Trips',
      history: true,
      onBack: () {},
      trail: [
        KCrumb(label: 'Home', onPressed: () {}),
        KCrumb(label: 'Desktop', onPressed: () {}),
      ],
      search: AppSearch(placeholder: 'Search Trips', onChanged: (_) {}),
      primary: KIconButton(icon: KIcons.plus, tooltip: 'Add here', primary: true, onPressed: () {}),
      actions: [KIconButton(icon: KIcons.slidersHorizontal, tooltip: 'View', onPressed: () {})],
      onClose: () {},
      sidebar: (header) => KSidebar(
        label: 'Places',
        header: header,
        sections: [
          KSidebarSection(
            items: [
              KSidebarItem(label: 'Desktop', icon: KIcons.layoutGrid, onPressed: () {}),
              KSidebarItem(label: 'Documents', icon: KIcons.fileText, onPressed: () {}),
              KSidebarItem(label: 'Downloads', icon: KIcons.download, onPressed: () {}),
            ],
          ),
          KSidebarSection(
            title: 'kept',
            items: [KSidebarItem(label: 'Trips', icon: KIcons.folder, selected: true, onPressed: () {})],
          ),
        ],
      ),
      body: (context, heading) => KMeasure(
        child: KTable<(String, String, String)>(
          lead: heading,
          columns: [
            KColumn(label: 'Name', cell: (_, f) => Text(f.$1)),
            KColumn(label: 'Kind', width: 100, muted: true, cell: (_, f) => Text(f.$2)),
            KColumn(label: 'Modified', width: 120, muted: true, cell: (_, f) => Text(f.$3)),
          ],
          rows: [for (var i = 0; i < 6; i++) ...rows],
          onPressed: (_) {},
        ),
      ),
    );
  }
}

/// An [AppScreen] for the input and width set by the knobs: a phone with touch,
/// or a small, medium or large window with a pointer.
Widget _appScreen(BuildContext context) {
  final shape = context.knobs.object.dropdown<(String, Size, KDensity)>(
    label: 'shape',
    options: const [
      ('phone, touch', Size(390, 844), KDensity.comfortable),
      ('small window, pointer', Size(480, 600), KDensity.compact),
      ('medium window, pointer', Size(820, 600), KDensity.compact),
      ('large window, pointer', Size(1280, 800), KDensity.compact),
    ],
    initialOption: ('phone, touch', const Size(390, 844), KDensity.comfortable),
    labelBuilder: (s) => s.$1,
  );
  return framed(
    shape.$2,
    KDensityScope(
      density: shape.$3,
      child: const KPage(child: _SidebarWindow()),
    ),
  );
}

Widget _fileTile(BuildContext context) {
  final size = context.knobs.object.dropdown(
    label: 'size',
    options: KTileSize.values,
    initialOption: KTileSize.medium,
    labelBuilder: (s) => s.name,
  );
  final choosing = context.knobs.boolean(label: 'choosing');
  final ticked = context.knobs.boolean(label: 'ticked', initialValue: true);
  final selected = context.knobs.boolean(label: 'selected');
  final long = context.knobs.boolean(label: 'long names');
  final checked = choosing ? ticked : null;
  return _page(
    KSpan(
      columns: 4,
      child: KGrid(
        children: [
          KFileTile.text(
            name: long ? 'Groceries for the week after the trip to Lisbon.md' : 'Groceries.md',
            title: 'Groceries',
            excerpt: 'Oat milk, lemons, rice, something for Friday',
            size: size,
            checked: checked,
            selected: selected,
            onPressed: () {},
          ),
          KFileTile.picture(
            name: long ? 'Allotment in the spring, from the shed.jpg' : 'Allotment.jpg',
            image: _picture,
            size: size,
            checked: checked,
            selected: selected,
            onPressed: () {},
          ),
          KFileTile.folder(
            name: 'Trips',
            count: 7,
            size: size,
            checked: checked,
            selected: selected,
            contents: const [
              KFileIcon(swatch: KSwatchName.sky, icon: KIcons.image),
              KFileIcon(swatch: KSwatchName.butter, icon: KIcons.stickyNote),
              KFileIcon(type: 'PDF'),
            ],
            onPressed: () {},
          ),
          KFileTile.document(
            name: long ? 'Lease for the flat on the corner 2026.pdf' : 'Lease 2026',
            type: 'PDF',
            detail: '3 pages · 28 Nov',
            size: size,
            checked: checked,
            selected: selected,
            onPressed: () {},
          ),
        ],
      ),
    ),
  );
}

Widget _table(BuildContext context) {
  final count = context.knobs.int.slider(label: 'rows', initialValue: 6, min: 0, max: 40);
  final choosing = context.knobs.boolean(label: 'choosing');
  final loading = context.knobs.boolean(label: 'loading');
  const kinds = [('Note', 'md'), ('Sheet', 'ods'), ('PDF', 'pdf'), ('Picture', 'jpg')];
  final rows = [
    for (var i = 0; i < count; i++) ('File ${i + 1}.${kinds[i % 4].$2}', kinds[i % 4].$1, '${(i % 28) + 1} Nov'),
  ];
  return _SortedTable(rows: rows, choosing: choosing, loading: loading);
}

/// A table that sorts when its headers are pressed.
class _SortedTable extends StatefulWidget {
  const _SortedTable({required this.rows, required this.choosing, required this.loading});

  final List<(String, String, String)> rows;
  final bool choosing;
  final bool loading;

  @override
  State<_SortedTable> createState() => _SortedTableState();
}

class _SortedTableState extends State<_SortedTable> {
  var _by = 0;
  var _ascending = true;
  final _ticked = <String>{};

  @override
  Widget build(BuildContext context) {
    String key((String, String, String) f) => switch (_by) {
      1 => f.$2,
      2 => f.$3,
      _ => f.$1,
    };
    final rows = [...widget.rows]..sort((a, b) => _ascending ? key(a).compareTo(key(b)) : key(b).compareTo(key(a)));
    return KTable<(String, String, String)>(
      columns: [
        KColumn(label: 'Name', cell: (_, f) => Text(f.$1)),
        KColumn(label: 'Kind', width: 100, muted: true, cell: (_, f) => Text(f.$2)),
        KColumn(label: 'Modified', width: 100, muted: true, cell: (_, f) => Text(f.$3)),
      ],
      rows: rows,
      sortColumn: _by,
      ascending: _ascending,
      onSort: (by, ascending) => setState(() {
        _by = by;
        _ascending = ascending;
      }),
      onPressed: (f) => setState(() => _ticked.contains(f.$1) ? _ticked.remove(f.$1) : _ticked.add(f.$1)),
      checkedOf: (f) => widget.choosing ? _ticked.contains(f.$1) : null,
      onCheckAll: (all) => setState(() => all ? _ticked.addAll(rows.map((f) => f.$1)) : _ticked.clear()),
      loading: widget.loading,
      empty: const KEmpty(title: 'no files here', message: 'What you put in this folder shows here.'),
    );
  }
}

/// A specimen with its name above it.
class _Specimen extends StatelessWidget {
  const _Specimen(this.name, this.child);

  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      KSectionLabel(
        name,
        padding: const EdgeInsets.only(top: KSpace.s24, bottom: KSpace.s12),
      ),
      child,
    ],
  );
}

const _gap = SizedBox(width: KSpace.s12, height: KSpace.s12);

class _Grid extends StatelessWidget {
  const _Grid();

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final typography = theme.typography;
    Widget cell(int columns) => KGridCell(
      columns: columns,
      child: KTile(
        child: Center(child: Text('$columns', style: typography.label)),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final grid = KLayoutGrid.forContent(constraints.maxWidth);
        final n = grid.columns;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Specimen(
              'KLayoutGrid: ${grid.columns} columns, a ${grid.gutter.round()}px gutter, a ${grid.margin.round()}px margin at this width',
              KGrid(
                rows: const KGridRows.extent(KSpace.s40),
                children: [
                  cell(n),
                  for (var i = 0; i < 2; i++) cell(n ~/ 2),
                  for (var i = 0; i < 4; i++) cell(n ~/ 4),
                  for (var i = 0; i < n; i++) cell(1),
                ],
              ),
            ),
            _Specimen(
              'Every line height on the 4px baseline; "grid" shows it',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (name, style) in [
                    ('display', typography.display),
                    ('title', typography.title),
                    ('headline', typography.headline),
                    ('body', typography.body),
                    ('bodySmall', typography.bodySmall),
                    ('caption', typography.caption),
                  ])
                    Text('$name, ${(style.fontSize! * style.height!).round()}px lines', style: style),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Colours extends StatelessWidget {
  const _Colours();

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final c = theme.colors;
    final roles = {
      'background': c.background,
      'surfaceSunken': c.surfaceSunken,
      'surfaceRaised': c.surfaceRaised,
      'ink': c.ink,
      'inkMuted': c.inkMuted,
      'inkFaint': c.inkFaint,
      'rule': c.rule,
      'ruleStrong': c.ruleStrong,
      'accent': c.accent,
      'accentInk': c.accentInk,
      'accentSubtle': c.accentSubtle,
      'danger': c.danger,
      'dangerInk': c.dangerInk,
      'focus': c.focus,
      'inverse': c.inverse,
    };
    Widget chip(String name, Color fill, {Color? ink}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: const BorderRadius.all(KRadius.control),
            border: Border.all(color: c.rule),
          ),
          padding: const EdgeInsets.all(KSpace.s8),
          child: ink == null ? null : Text('Aa', style: theme.typography.strong.copyWith(color: ink)),
        ),
        const SizedBox(height: KSpace.s4),
        Text(name, style: theme.typography.caption.copyWith(color: c.inkMuted)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Specimen(
          'Roles',
          KGrid(
            rows: KGridRows.content,
            itemWidth: 120,
            children: [for (final e in roles.entries) chip(e.key, e.value)],
          ),
        ),
        _Specimen(
          'Swatches',
          KGrid(
            rows: KGridRows.content,
            itemWidth: 120,
            children: [for (final s in theme.swatches.all) chip(s.name.name, s.paper, ink: s.ink)],
          ),
        ),
      ],
    );
  }
}

class _Type extends StatelessWidget {
  const _Type();

  @override
  Widget build(BuildContext context) {
    final t = KlakuTheme.of(context).typography;
    final muted = KlakuTheme.of(context).colors.inkMuted;
    Widget row(String name, TextStyle style, String sample) => Padding(
      padding: const EdgeInsets.only(bottom: KSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$name · ${style.fontSize!.round()} / ${style.fontWeight!.value}',
            style: t.caption.copyWith(color: muted),
          ),
          Text(sample, style: style),
        ],
      ),
    );
    return _Specimen(
      'Scale',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row('hero', t.hero, '07:52'),
          row('display', t.display, 'notes'),
          row('heading', t.heading, 'add here'),
          row('title', t.title, 'Groceries'),
          row('headline', t.headline, 'Delete this note?'),
          row('name', t.name, 'Lease 2026.pdf'),
          row('strong', t.strong, 'Ideas for the site'),
          row('body', t.body, 'Each note is a plain text file, yours to open in anything.'),
          row('bodySmall', t.bodySmall, 'Reopens the notes you left open'),
          row('label', t.label, 'Use this folder'),
          row('caption', t.caption, '09:12 · 12 Nov · 1,024'),
          row('micro', t.micro, 'new   search   more'),
        ],
      ),
    );
  }
}

class _Icons extends StatelessWidget {
  const _Icons();

  static const _some = {
    'plus': KIcons.plus,
    'x': KIcons.x,
    'search': KIcons.search,
    'ellipsis': KIcons.ellipsis,
    'list': KIcons.list,
    'settings2': KIcons.settings2,
    'trash2': KIcons.trash2,
    'check': KIcons.check,
    'externalLink': KIcons.externalLink,
    'folderOpen': KIcons.folderOpen,
    'pencil': KIcons.pencil,
    'share2': KIcons.share2,
    'calendar': KIcons.calendar,
    'bell': KIcons.bell,
    'star': KIcons.star,
    'lock': KIcons.lock,
  };

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return _Specimen(
      'Lucide, as KIcons.name; every Lucide icon is there',
      KGrid(
        rows: KGridRows.content,
        itemWidth: 88,
        children: [
          for (final MapEntry(key: name, value: icon) in _some.entries)
            Column(
              children: [
                Icon(icon, size: 24),
                const SizedBox(height: KSpace.s4),
                Text(name, style: theme.typography.caption.copyWith(color: theme.colors.inkMuted)),
              ],
            ),
        ],
      ),
    );
  }
}

class _Buttons extends StatelessWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Specimen(
        'KButton',
        Wrap(
          spacing: KSpace.s8,
          runSpacing: KSpace.s8,
          children: [
            KButton(label: 'Primary', variant: KButtonVariant.primary, onPressed: () {}),
            KButton(label: 'Secondary', onPressed: () {}),
            KButton(label: 'Ghost', variant: KButtonVariant.ghost, onPressed: () {}),
            KButton(label: 'Danger', icon: KIcons.trash2, variant: KButtonVariant.danger, onPressed: () {}),
            const KButton(label: 'Disabled', onPressed: null),
            const KButton(label: 'Sync', onPressed: null, disabledReason: 'No network, so nothing to sync with'),
          ],
        ),
      ),
      _Specimen(
        'Too narrow: the last commands fold into "more", the segments into a select',
        SizedBox(
          width: 260,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KCommandBar(
                children: [
                  for (final (icon, label) in [
                    (KIcons.plus, 'new'),
                    (KIcons.search, 'search'),
                    (KIcons.share2, 'share'),
                    (KIcons.pencil, 'rename'),
                    (KIcons.trash2, 'delete'),
                  ])
                    KCommandButton(icon: icon, label: label, onPressed: () {}),
                ],
              ),
              _gap,
              KSegmented<int>(
                label: 'Text size',
                segments: const [
                  KSegment(value: 1, label: 'small'),
                  KSegment(value: 2, label: 'medium'),
                  KSegment(value: 3, label: 'large'),
                  KSegment(value: 4, label: 'larger'),
                ],
                selected: 2,
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
      _Specimen(
        'A press that takes a while: busy past a moment, a second press ignored',
        Wrap(
          spacing: KSpace.s8,
          runSpacing: KSpace.s8,
          children: [
            KButton(
              label: 'Save',
              variant: KButtonVariant.primary,
              onPressed: () => Future<void>.delayed(const Duration(seconds: 2)),
            ),
            KButton(label: 'Quick', onPressed: () => Future<void>.delayed(const Duration(milliseconds: 40))),
            KIconButton(
              icon: KIcons.refreshCw,
              tooltip: 'Refresh',
              onPressed: () => Future<void>.delayed(const Duration(seconds: 2)),
            ),
            KCommandButton(
              icon: KIcons.download,
              label: 'fetch',
              onPressed: () => Future<void>.delayed(const Duration(seconds: 2)),
            ),
          ],
        ),
      ),
      _Specimen(
        'KIconButton',
        Row(
          children: [
            KIconButton(
              icon: KIcons.plus,
              tooltip: 'New',
              shortcut: const SingleActivator(LogicalKeyboardKey.keyN, control: true),
              onPressed: () {},
            ),
            KIconButton(icon: KIcons.ellipsis, tooltip: 'Selected', selected: true, onPressed: () {}),
            const KIconButton(icon: KIcons.x, tooltip: 'Disabled', onPressed: null),
            const KIconButton(icon: KIcons.refreshCw, tooltip: 'Sync', onPressed: null, disabledReason: 'No network'),
          ],
        ),
      ),
      _Specimen(
        'KCommandBar',
        KCommandBar(
          children: [
            KCommandButton(icon: KIcons.plus, label: 'new', onPressed: () {}),
            KCommandButton(icon: KIcons.search, label: 'search', selected: true, onPressed: () {}),
            KCommandButton(icon: KIcons.ellipsis, label: 'more', onPressed: () {}),
          ],
        ),
      ),
    ],
  );
}

class _Toggles extends StatefulWidget {
  const _Toggles();

  @override
  State<_Toggles> createState() => _TogglesState();
}

class _TogglesState extends State<_Toggles> {
  bool _box = true;
  bool _switch = false;
  int _segment = 1;
  KSwatchName _swatch = KSwatchName.sage;

  @override
  Widget build(BuildContext context) {
    final swatches = KlakuTheme.of(context).swatches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Specimen('KCheckbox', KCheckbox(value: _box, label: 'Bold', onChanged: (v) => setState(() => _box = v))),
        _Specimen(
          'KSwitch',
          KSwitch(value: _switch, semanticLabel: 'Wrap', onChanged: (v) => setState(() => _switch = v)),
        ),
        _Specimen(
          'KSegmented',
          KSegmented<int>(
            segments: const [
              KSegment(value: 0, label: 'Small'),
              KSegment(value: 1, label: 'Default'),
              KSegment(value: 2, label: 'Large'),
            ],
            selected: _segment,
            onChanged: (v) => setState(() => _segment = v),
          ),
        ),
        _Specimen(
          'KSwatchPicker',
          KSwatchPicker<KSwatchName>(
            values: KSwatchName.values,
            selected: _swatch,
            onSelected: (v) => setState(() => _swatch = v),
            colorOf: (v) => swatches[v].paper,
            checkColorOf: (v) => swatches[v].ink,
            labelOf: (v) => v.name,
          ),
        ),
      ],
    );
  }
}

class _Fields extends StatelessWidget {
  const _Fields();

  @override
  Widget build(BuildContext context) => const KSpan(
    columns: 4,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Specimen('Boxed', KTextField(placeholder: 'Search', leading: Icon(KIcons.search))),
        _gap,
        KTextField(placeholder: 'Folder', errorText: 'Could not use that folder.'),
        _gap,
        KTextField(placeholder: 'Several lines', maxLines: 4, minLines: 3),
        _Specimen(
          'Bare, for an editor',
          SizedBox(
            height: 120,
            child: KTextField(
              variant: KTextFieldVariant.bare,
              placeholder: 'Take a note…',
              maxLines: null,
              expands: true,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Lists extends StatefulWidget {
  const _Lists();

  @override
  State<_Lists> createState() => _ListsState();
}

class _ListsState extends State<_Lists> {
  bool _login = true;
  int _selected = 1;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Groceries', 'Oat milk, lemons, sourdough', const Duration(minutes: 5), KSwatchName.butter),
      ('Ideas for the site', 'A page per app, the demo above the fold', const Duration(days: 3), KSwatchName.lilac),
      ('Books to read', 'The Dispossessed, Piranesi, Stoner', const Duration(days: 26), KSwatchName.sage),
    ];
    return _Specimen(
      'KList sets KListRows: coloured ones as tiles, plain ones ruled',
      DecoratedBox(
        decoration: BoxDecoration(border: Border.all(color: KlakuTheme.of(context).colors.rule)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: KSpace.s12),
            const KPageTitle(title: 'notes'),
            KList.of(shrinkWrap: true, [
              for (final (i, (title, subtitle, age, swatch)) in rows.indexed)
                KListRow(
                  swatch: swatch,
                  title: Text(title),
                  subtitle: KTimeAgo(DateTime.now().subtract(age), builder: (_, ago) => Text('$ago · $subtitle')),
                  selected: i == _selected,
                  onPressed: () => setState(() => _selected = i),
                ),
            ]),
            const KSectionLabel('Startup'),
            KListRow(
              title: const Text('Start at login'),
              subtitle: const Text('Reopens what was open'),
              semanticsToggled: _login,
              onPressed: () => setState(() => _login = !_login),
              trailing: ExcludeSemantics(
                child: KSwitch(value: _login, onChanged: (v) => setState(() => _login = v)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tiles extends StatefulWidget {
  const _Tiles();

  @override
  State<_Tiles> createState() => _TilesState();
}

class _TilesState extends State<_Tiles> {
  String? _opened;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final typography = theme.typography;
    void open(String name) => setState(() => _opened = name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Specimen(
          'KGrid packs KAppTiles, small, medium and wide',
          KSpan(
            columns: 4,
            child: KGrid(
              children: [
                KAppTile(
                  label: 'Calendar',
                  swatch: KSwatchName.sage,
                  onPressed: () => open('Calendar'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('10:30', style: typography.label),
                      Text('Dentist', style: typography.title),
                      Text('then lunch with Mara', style: typography.bodySmall),
                    ],
                  ),
                ),
                KAppTile(
                  label: 'Notes',
                  swatch: KSwatchName.butter,
                  onPressed: () => open('Notes'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Groceries', style: typography.strong),
                      Text('Oat milk, lemons, rice, something for Friday', style: typography.bodySmall),
                    ],
                  ),
                ),
                KAppTile(
                  label: 'Photos',
                  icon: KIcons.image,
                  swatch: KSwatchName.rose,
                  onPressed: () => open('Photos'),
                ),
                KAppTile(
                  label: 'Phone',
                  icon: KIcons.phone,
                  size: KTileSize.small,
                  swatch: KSwatchName.stone,
                  onPressed: () => open('Phone'),
                ),
                KAppTile(
                  label: 'Messages',
                  icon: KIcons.messageSquare,
                  count: 2,
                  size: KTileSize.small,
                  swatch: KSwatchName.sky,
                  onPressed: () => open('Messages'),
                ),
                KAppTile(
                  label: 'Camera',
                  icon: KIcons.camera,
                  size: KTileSize.small,
                  swatch: KSwatchName.lilac,
                  onPressed: () => open('Camera'),
                ),
                KAppTile(
                  label: 'Terminal',
                  icon: KIcons.squareTerminal,
                  size: KTileSize.small,
                  swatch: KSwatchName.graphite,
                  onPressed: () => open('Terminal'),
                ),
                KAppTile(
                  label: 'Music',
                  size: KTileSize.wide,
                  swatch: KSwatchName.graphite,
                  onPressed: () => open('Music'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Low Tide', style: typography.title),
                      Text('Marlow Rivers', style: typography.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: KSpace.s12),
          child: Text(
            _opened == null ? 'Press a tile.' : 'Opened $_opened.',
            style: typography.bodySmall.copyWith(color: theme.colors.inkMuted),
          ),
        ),
        const _Specimen(
          'KTileBoard: hold a tile to arrange; tap outside the tiles when done',
          KSpan(columns: 4, child: _Board()),
        ),
        _Specimen(
          'KKeys: keys touched as one surface; a key held repeats or does more',
          KSpan(
            columns: 4,
            child: KKeys(
              columns: 20,
              rowHeight: KSpace.s48,
              rows: [
                for (final row in ['q w e r t y u i o p', 'a s d f g h j k l'])
                  [
                    if (row.length < 19) const KKey.gap(),
                    for (final l in row.split(' '))
                      KKey(
                        label: l,
                        span: 2,
                        onPressed: () => open(l),
                        child: Text(l, style: typography.title),
                      ),
                    if (row.length < 19) const KKey.gap(),
                  ],
                [
                  KKey(
                    label: 'Shift',
                    span: 3,
                    kind: KKeyKind.tinted,
                    toggled: true,
                    onPressed: () {},
                    child: const Icon(KIcons.arrowBigUp),
                  ),
                  for (final l in 'z x c v b n m'.split(' '))
                    KKey(
                      label: l,
                      span: 2,
                      onPressed: () => open(l),
                      child: Text(l, style: typography.title),
                    ),
                  KKey(
                    label: 'Backspace',
                    span: 3,
                    kind: KKeyKind.function,
                    repeats: true,
                    onPressed: () {},
                    child: const Icon(KIcons.delete),
                  ),
                ],
                [
                  KKey(
                    label: 'Digits',
                    span: 3,
                    kind: KKeyKind.function,
                    onPressed: () {},
                    child: Text('?123', style: typography.label),
                  ),
                  KKey(
                    label: 'Space',
                    span: 14,
                    onPressed: () => open('space'),
                    child: Text('space', style: typography.label),
                  ),
                  KKey(
                    label: 'Search',
                    span: 3,
                    kind: KKeyKind.primary,
                    onPressed: () {},
                    child: const Icon(KIcons.search),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Pivots extends StatelessWidget {
  const _Pivots();

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    Widget view(String words) => Padding(
      padding: EdgeInsets.all(KLayoutGrid.of(context).margin),
      child: Text(words, style: theme.typography.body.copyWith(color: theme.colors.inkMuted)),
    );
    return _Specimen(
      'KPivot: views under headers that run off the edge; swipe, press a header, or use the arrow keys',
      DecoratedBox(
        decoration: BoxDecoration(border: Border.all(color: theme.colors.rule)),
        child: SizedBox(
          height: KSpace.s48 * 7,
          child: KPivot(
            items: [
              KPivotItem(label: 'start', builder: (_) => view('Pinned tiles.')),
              KPivotItem(label: 'apps', builder: (_) => view('Every app, A to Z.')),
              KPivotItem(label: 'people', builder: (_) => view('The people you talk to most.')),
              KPivotItem(label: 'recent', builder: (_) => view('What you had open.')),
            ],
          ),
        ),
      ),
    );
  }
}

class _Menus extends StatefulWidget {
  const _Menus();

  @override
  State<_Menus> createState() => _MenusState();
}

class _MenusState extends State<_Menus> {
  final _context = KMenuController();
  String _last = 'Nothing yet.';
  var _sortBy = 'name';

  List<Widget> _items() => [
    KMenuItem(icon: KIcons.externalLink, label: 'Open', onPressed: () => setState(() => _last = 'Open')),
    KMenuItem(
      icon: KIcons.settings2,
      label: 'Settings…',
      shortcut: const SingleActivator(LogicalKeyboardKey.comma, control: true),
      onPressed: () => setState(() => _last = 'Settings'),
    ),
    const KMenuDivider(),
    KMenuItem(icon: KIcons.trash2, label: 'Delete', danger: true, onPressed: () => setState(() => _last = 'Delete')),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Specimen(
          'KMenuAnchor from a button',
          KMenuAnchor(
            items: _items(),
            builder: (context, menu, _) => KButton(
              label: 'Open menu',
              icon: KIcons.chevronDown,
              onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            ),
          ),
        ),
        _Specimen(
          'A choice: the one chosen ticked',
          KMenuAnchor(
            items: [
              for (final by in const ['name', 'kind', 'date modified'])
                KMenuItem(label: 'Sort by $by', checked: _sortBy == by, onPressed: () => setState(() => _sortBy = by)),
            ],
            builder: (context, menu, _) => KButton(
              label: 'Sort by $_sortBy',
              icon: KIcons.chevronDown,
              onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            ),
          ),
        ),
        _Specimen(
          'A context menu: right-click or long-press',
          KMenuAnchor(
            controller: _context,
            items: _items(),
            child: GestureDetector(
              onSecondaryTapUp: (d) => _context.openAt(d.globalPosition),
              onLongPressStart: (d) => _context.openAt(d.globalPosition),
              child: Container(
                height: 120,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colors.surfaceSunken,
                  border: Border.all(color: theme.colors.rule),
                  borderRadius: const BorderRadius.all(KRadius.control),
                ),
                child: Text('Here', style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted)),
              ),
            ),
          ),
        ),
        _gap,
        Text('Last chosen: $_last', style: theme.typography.caption.copyWith(color: theme.colors.inkMuted)),
        _Specimen(
          'KTooltip',
          KTooltip(
            message: 'A tooltip',
            shortcut: const SingleActivator(LogicalKeyboardKey.keyT, control: true),
            child: KButton(label: 'Hover me', onPressed: () {}),
          ),
        ),
      ],
    );
  }
}

class _Dialogs extends StatelessWidget {
  const _Dialogs();

  @override
  Widget build(BuildContext context) => _Specimen(
    'showKConfirm and showKDialog',
    Wrap(
      spacing: KSpace.s8,
      children: [
        KButton(
          label: 'Confirm',
          onPressed: () => showKConfirm(
            context,
            title: 'Delete this note?',
            message: 'It cannot be brought back.',
            confirmLabel: 'Delete',
            danger: true,
          ),
        ),
        KButton(
          label: 'Dialog',
          onPressed: () => showKDialog<void>(
            context: context,
            builder: (context) => KDialog(
              title: 'Notes folder',
              body: const Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Each note is a text file in this folder.'),
                  SizedBox(height: KSpace.s16),
                  KTextField(placeholder: '~/Notes', autofocus: true),
                ],
              ),
              actions: [
                KButton(label: 'Cancel', variant: KButtonVariant.ghost, onPressed: () => Navigator.pop(context)),
                KButton(
                  label: 'Use this folder',
                  variant: KButtonVariant.primary,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// A home screen to arrange: positioned tiles, with gaps.
class _Board extends StatefulWidget {
  const _Board();

  @override
  State<_Board> createState() => _BoardState();
}

class _BoardState extends State<_Board> {
  final _controller = KTileBoardController();
  final _menu = KMenuController();
  String? _said;

  static const _apps = {
    'Phone': (KIcons.phone, KSwatchName.stone),
    'Messages': (KIcons.messageSquare, KSwatchName.sky),
    'Camera': (KIcons.camera, KSwatchName.lilac),
    'Photos': (KIcons.image, KSwatchName.rose),
    'Music': (KIcons.music, KSwatchName.graphite),
    'Notes': (KIcons.stickyNote, KSwatchName.butter),
    'Maps': (KIcons.map, KSwatchName.sage),
  };

  var _layout = KTileLayout(4, {
    'Phone': const KTilePlace(KTileSize.medium, 0, 0),
    'Messages': const KTilePlace(KTileSize.small, 2, 0),
    'Camera': const KTilePlace(KTileSize.small, 3, 1),
    'Photos': const KTilePlace(KTileSize.small, 0, 2),
    'Music': const KTilePlace(KTileSize.wide, 0, 3),
    'Notes': const KTilePlace(KTileSize.small, 2, 2),
    'Maps': const KTilePlace(KTileSize.small, 3, 5),
  });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final said = _said;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _controller.done,
      child: KMenuAnchor(
        controller: _menu,
        items: [KMenuItem(label: 'A tile\'s menu', onPressed: () {})],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KTileBoard(
              controller: _controller,
              layoutOf: (columns) => _layout.columns == columns ? _layout : _layout.fitted(columns),
              onArranged: (layout) => setState(() => _layout = layout),
              onResize: (id, size) => setState(() => _layout = _layout.resized(id, size)),
              onRemove: (id) => setState(() {
                _layout = _layout.removed(id);
                _said = 'Unpinned $id.';
              }),
              onMenu: (id, at) => _menu.openAt(at),
              onHoldHole: (column, row, _) => showKSheet<void>(
                context: context,
                title: 'add here',
                builder: (context) => KListRow(
                  leading: const KFileIcon(swatch: KSwatchName.butter, icon: KIcons.stickyNote),
                  title: const Text('New note'),
                  subtitle: Text('In column $column, row $row'),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              tileBuilder: (context, id) {
                final (icon, swatch) = _apps[id]!;
                return KAppTile(
                  label: id,
                  icon: icon,
                  size: _layout.places[id]?.size ?? KTileSize.small,
                  swatch: swatch,
                  onPressed: () => setState(() => _said = 'Opened $id.'),
                  onContextMenu: _menu.openAt,
                );
              },
            ),
            if (said != null)
              Padding(
                padding: const EdgeInsets.only(top: KSpace.s12),
                child: Text(said, style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Specimen(
        'KToast, with showKToast',
        Wrap(
          spacing: KSpace.s8,
          children: [
            KButton(
              label: 'Toast',
              onPressed: () => showKToast(context, const KToast(message: 'Saved')),
            ),
            KButton(
              label: 'Toast with undo',
              onPressed: () => showKToast(
                context,
                KToast(
                  message: 'Note deleted',
                  action: 'undo',
                  onAction: () => showKToast(context, const KToast(message: 'Note back')),
                ),
              ),
            ),
          ],
        ),
      ),
      const _Specimen(
        'KMessage, by intent',
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KMessage(message: 'Notes changed outside the app have been read again.'),
            _gap,
            KMessage(title: 'A new version', message: 'Klaku Notes 1.2 is ready.', intent: KIntent.accent),
            _gap,
            KMessage(title: 'Could not read the folder', message: '~/Notes is not there.', intent: KIntent.danger),
          ],
        ),
      ),
      const _Specimen(
        'KProgress, known and not',
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KProgress(label: 'Copying', value: 0.35),
            _gap,
            KProgress(label: 'Reading'),
          ],
        ),
      ),
      const _Specimen(
        'KBadge',
        Row(
          children: [
            KBadge('new'),
            _gap,
            KBadge('3', intent: KIntent.accent),
            _gap,
            KBadge('12', intent: KIntent.danger),
          ],
        ),
      ),
      const _Specimen('KEmpty', KEmpty(title: 'no notes yet', message: 'A note is kept as you type it.')),
    ],
  );
}

class _Inputs extends StatefulWidget {
  const _Inputs();

  @override
  State<_Inputs> createState() => _InputsState();
}

class _InputsState extends State<_Inputs> {
  var _mode = 1;
  var _size = 0.4;
  var _colour = 'butter';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Specimen(
        'KRadioGroup',
        KRadioGroup<int>(
          choices: const [
            KRadio(value: 1, label: 'Follow the system'),
            KRadio(value: 2, label: 'Light'),
            KRadio(value: 3, label: 'Dark'),
          ],
          selected: _mode,
          onChanged: (v) => setState(() => _mode = v),
        ),
      ),
      _Specimen(
        'KSlider',
        KSlider(
          label: 'Text size',
          value: _size,
          step: 0.05,
          valueLabel: (v) => '${(80 + v * 100).round()}%',
          onChanged: (v) => setState(() => _size = v),
        ),
      ),
      _Specimen(
        'KSelect and KLink',
        Row(
          children: [
            KSelect<String>(
              label: 'Colour of new notes',
              values: const ['butter', 'sage', 'rose', 'lilac', 'sky'],
              selected: _colour,
              labelOf: (v) => v,
              onChanged: (v) => setState(() => _colour = v),
            ),
            _gap,
            KLink('klaku.org', onPressed: () => showKToast(context, const KToast(message: 'Would open klaku.org'))),
          ],
        ),
      ),
      const _Specimen('KSearchField', SizedBox(width: 320, child: KSearchField())),
    ],
  );
}

class _Containers extends StatefulWidget {
  const _Containers();

  @override
  State<_Containers> createState() => _ContainersState();
}

class _ContainersState extends State<_Containers> {
  var _split = 0.35;
  var _bold = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Specimen(
        'KToolbar: one Tab stop, the arrows along it',
        Row(
          children: [
            KToolbar(
              label: 'Text',
              tools: [
                KTool(
                  icon: KIcons.bold,
                  tooltip: 'Bold',
                  shortcut: const SingleActivator(LogicalKeyboardKey.keyB, control: true),
                  selected: _bold,
                  onPressed: () => setState(() => _bold = !_bold),
                ),
                KTool(
                  icon: KIcons.italic,
                  tooltip: 'Italic',
                  shortcut: const SingleActivator(LogicalKeyboardKey.keyI, control: true),
                  onPressed: () {},
                ),
                KTool(icon: KIcons.strikethrough, tooltip: 'Strikethrough', onPressed: () {}),
              ],
            ),
          ],
        ),
      ),
      _Specimen(
        'KPopover',
        Row(
          children: [
            KPopover(
              label: 'Rename',
              builder: (context, controller, _) => KButton(label: 'rename', onPressed: controller.open),
              content: (context) => const SizedBox(width: 240, child: KTextField(placeholder: 'Name')),
            ),
          ],
        ),
      ),
      _Specimen(
        'KSplitView: drag the rule, or the arrows on it',
        SizedBox(
          height: 200,
          child: DecoratedBox(
            decoration: BoxDecoration(border: Border.all(color: KlakuTheme.of(context).colors.rule)),
            child: KSplitView(
              fraction: _split,
              minEnd: 160,
              onChanged: (f) => setState(() => _split = f),
              start: const Padding(padding: EdgeInsets.all(KSpace.s16), child: Text('the list')),
              end: const Padding(padding: EdgeInsets.all(KSpace.s16), child: Text('the note open')),
            ),
          ),
        ),
      ),
    ],
  );
}

/// The components file managers and file-based desktops are built from.
class _Files extends StatefulWidget {
  const _Files();

  @override
  State<_Files> createState() => _FilesState();
}

class _FilesState extends State<_Files> {
  final _selection = KSelection<String>();
  var _sortBy = 0;
  var _ascending = true;
  var _place = 'Desktop';
  String? _said;

  static const _files = [
    ('Groceries.md', 'Note', 'Today'),
    ('Taxes.ods', 'Sheet', '20 Nov'),
    ('Lease 2026.pdf', 'PDF', '28 Nov'),
    ('Trips', 'Folder', '30 Nov'),
  ];

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  void _say(String said) => setState(() => _said = said);

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final rows = [..._files]
      ..sort((a, b) {
        final key = switch (_sortBy) {
          1 => (a.$2, b.$2),
          2 => (a.$3, b.$3),
          _ => (a.$1, b.$1),
        };
        return _ascending ? key.$1.compareTo(key.$2) : key.$2.compareTo(key.$1);
      });
    KMenuItem folder(String name) =>
        KMenuItem(label: name, icon: KIcons.folder, onPressed: () => _say('Went to $name.'));
    return ListenableBuilder(
      listenable: _selection,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Specimen(
            'KPageTitle with a trail: each step goes back, its chevron opens what is in it',
            KPageTitle(
              title: 'Lisbon',
              trail: [
                KCrumb(
                  label: 'Desktop',
                  onPressed: () => _say('Went to Desktop.'),
                  items: [folder('Trips'), folder('Letters'), folder('Recipes')],
                ),
                KCrumb(
                  label: 'Trips',
                  onPressed: () => _say('Went to Trips.'),
                  onDrop: (f) => _say('Moved $f to Trips.'),
                  items: [folder('Lisbon'), folder('Porto 2024'), folder('Skye')],
                ),
              ],
            ),
          ),
          _Specimen(
            'KFileTile: a text, a folder, a document; KFileIcon, a file\'s mark',
            KSpan(
              columns: 4,
              child: KGrid(
                children: [
                  KFileTile.text(
                    name: 'Groceries.md',
                    title: 'Groceries',
                    excerpt: 'Oat milk, lemons, rice, something for Friday',
                    checked: _selection.checkedOf('Groceries.md'),
                    onPressed: () => _press('Groceries.md'),
                    onContextMenu: (_) => _selection.toggle('Groceries.md'),
                  ),
                  KFileTile.folder(
                    name: 'Trips',
                    count: 7,
                    checked: _selection.checkedOf('Trips'),
                    contents: const [
                      KFileIcon(swatch: KSwatchName.sky, icon: KIcons.image),
                      KFileIcon(swatch: KSwatchName.butter, icon: KIcons.stickyNote),
                      KFileIcon(type: 'PDF'),
                    ],
                    onPressed: () => _press('Trips'),
                    onContextMenu: (_) => _selection.toggle('Trips'),
                  ),
                  KFileTile.document(
                    name: 'Lease 2026',
                    type: 'PDF',
                    detail: '3 pages · 28 Nov',
                    checked: _selection.checkedOf('Lease 2026.pdf'),
                    onPressed: () => _press('Lease 2026.pdf'),
                    onContextMenu: (_) => _selection.toggle('Lease 2026.pdf'),
                  ),
                  KFileTile.folder(name: 'Letters', size: KTileSize.small, onPressed: () => _press('Letters')),
                  KFileTile.text(
                    name: 'Ideas.md',
                    excerpt: '',
                    size: KTileSize.small,
                    onPressed: () => _press('Ideas.md'),
                  ),
                ],
              ),
            ),
          ),
          _Specimen(
            'KTable: press a header to sort, drag its end to widen; hold or right-click a tile above to choose',
            SizedBox(
              height: 200,
              child: KTable<(String, String, String)>(
                columns: [
                  KColumn(label: 'Name', cell: (_, f) => Text(f.$1)),
                  KColumn(label: 'Kind', width: 100, muted: true, cell: (_, f) => Text(f.$2)),
                  KColumn(label: 'Modified', width: 100, muted: true, cell: (_, f) => Text(f.$3)),
                ],
                rows: rows,
                sortColumn: _sortBy,
                ascending: _ascending,
                onSort: (column, ascending) => setState(() {
                  _sortBy = column;
                  _ascending = ascending;
                }),
                onPressed: (f) => _press(f.$1),
                onContextMenu: (f, _) => _selection.toggle(f.$1),
                checkedOf: (f) => _selection.checkedOf(f.$1),
              ),
            ),
          ),
          KSelectionBar(
            selection: _selection,
            actions: [
              KCommandButton(
                icon: KIcons.folderInput,
                label: 'move',
                onPressed: () => _say('Moved ${_selection.length}.'),
              ),
              KCommandButton(icon: KIcons.trash2, label: 'delete', onPressed: _selection.clear),
            ],
          ),
          _Specimen(
            'KSidebar: one Tab stop, the arrows through it; narrow, icons. KDraggable onto a place or a step',
            SizedBox(
              height: 260,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 200,
                    child: KSidebar(
                      label: 'Places',
                      sections: [
                        KSidebarSection(
                          items: [
                            for (final (name, icon) in [
                              ('Desktop', KIcons.layoutGrid),
                              ('Documents', KIcons.fileText),
                              ('Downloads', KIcons.download),
                            ])
                              KSidebarItem(
                                label: name,
                                icon: icon,
                                selected: _place == name,
                                onPressed: () => setState(() => _place = name),
                                onDrop: (f) => _say('Moved $f to $name.'),
                              ),
                          ],
                        ),
                        KSidebarSection(
                          title: 'devices',
                          items: [
                            KSidebarItem(
                              label: 'Sandisk 32 GB',
                              icon: KIcons.usb,
                              trailing: KIconButton(
                                icon: KIcons.eject,
                                tooltip: 'Eject',
                                onPressed: () => _say('Ejected.'),
                              ),
                              onPressed: () => setState(() => _place = 'Sandisk 32 GB'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: KSpace.s16),
                  Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: 120,
                      height: 120,
                      child: KDraggable<String>(
                        data: 'Harbour.jpg',
                        child: KFileTile.document(
                          name: 'Harbour.jpg',
                          type: 'JPG',
                          detail: 'drag me',
                          onPressed: () {},
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _Specimen(
            'KFootBar: search, and a way to all apps, within a thumb\'s reach',
            KFootBar(
              actions: [KIconButton(icon: KIcons.layoutGrid, tooltip: 'All apps', onPressed: () => _say('All apps.'))],
              search: const KSearchField(),
            ),
          ),
          _Specimen(
            'showKSheet: rises from the foot under a finger, by its opener under a mouse',
            Row(
              children: [
                Builder(
                  builder: (context) => KButton(
                    label: 'add here',
                    onPressed: () => showKSheet<void>(
                      context: context,
                      title: 'add here',
                      builder: (context) => Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          KListRow(
                            leading: const KFileIcon(swatch: KSwatchName.butter, icon: KIcons.stickyNote),
                            title: const Text('New note'),
                            subtitle: const Text('Untitled.md'),
                            onPressed: () => Navigator.pop(context),
                          ),
                          KListRow(
                            leading: const KFileIcon(swatch: KSwatchName.sky, icon: KIcons.folderPlus),
                            title: const Text('New folder'),
                            subtitle: const Text('Opens in place'),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_said case final said?)
            Padding(
              padding: const EdgeInsets.only(top: KSpace.s12),
              child: Text(said, style: theme.typography.bodySmall.copyWith(color: theme.colors.inkMuted)),
            ),
        ],
      ),
    );
  }

  /// Opens an item when pressed, or toggles it during multi-selection.
  void _press(String name) => _selection.active ? _selection.toggle(name) : _say('Opened $name.');
}

/// A wallpaper behind two pages, drifting as they're swiped: the time over the
/// fade at the top, a tile on its own fill, and a frosted page of text over it.
class _Wallpaper extends StatefulWidget {
  const _Wallpaper();

  @override
  State<_Wallpaper> createState() => _WallpaperState();
}

class _WallpaperState extends State<_Wallpaper> {
  final _pages = KPagerController();

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final margin = KLayoutGrid.of(context).margin;
    return ListenableBuilder(
      listenable: _pages,
      builder: (context, pages) => KWallpaper(
        image: sampleWallpaper,
        position: _pages.hasClients && _pages.position.haveDimensions ? _pages.page ?? 0 : 0,
        child: pages!,
      ),
      child: KPage(
        background: const Color(0x00000000),
        child: KPager(
          controller: _pages,
          children: [
            Padding(
              padding: EdgeInsets.all(margin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const KToday(),
                  const Spacer(),
                  SizedBox.square(
                    dimension: 160,
                    child: KAppTile(label: 'Camera', swatch: KSwatchName.stone, icon: KIcons.camera, onPressed: () {}),
                  ),
                ],
              ),
            ),
            KFrosted(
              child: Padding(
                padding: EdgeInsets.all(margin),
                child: Text(
                  'Swiped to, a page over the picture, frosted.',
                  style: theme.typography.body.copyWith(color: theme.colors.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The emoji picker as a text field opens it, plus a field to open it from.
class _Emoji extends StatelessWidget {
  const _Emoji();

  @override
  Widget build(BuildContext context) {
    final memory = KEmojiMemory.instance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Specimen(
          'A field: Ctrl+. or Ctrl+; opens the emoji at the caret',
          SizedBox(width: 320, child: KTextField(placeholder: 'Type, then Ctrl+.')),
        ),
        _Specimen(
          'KEmojiPicker',
          SizedBox(
            width: 8 * KEmojiPicker.cell,
            height: 360,
            child: FutureBuilder(
              future: KEmoji.drawable(),
              initialData: KEmoji.drawableNow,
              builder: (context, groups) => groups.data == null
                  ? const KProgress(label: 'Reading the emoji')
                  : ListenableBuilder(
                      listenable: memory,
                      builder: (context, _) => KEmojiPicker(
                        groups: groups.data!,
                        recent: memory.recent,
                        shown: memory.shown,
                        onEmoji: (emoji, of) => memory.chose(emoji, of: of),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

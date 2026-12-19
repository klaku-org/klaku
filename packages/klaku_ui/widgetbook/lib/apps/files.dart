import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_files/views.dart';
import 'package:klaku_notes/views.dart' show Note, NoteView;
import 'package:klaku_ui/klaku_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import 'frame.dart';

/// Klaku Files: a folder on a phone as tiles or a list, the desktop folder as a
/// phone's home screen, the add sheet, and Files in a desktop window.
final files = WidgetbookFolder(
  name: 'Files',
  children: [
    WidgetbookComponent(
      name: 'FolderView',
      useCases: [
        WidgetbookUseCase(name: 'a folder on the desktop', builder: (context) => _folder(context, _trips)),
        WidgetbookUseCase(name: 'three folders deep', builder: (context) => _folder(context, _lisbon)),
        WidgetbookUseCase(
          name: 'things chosen',
          builder: (context) => _Choosing(
            state: _trips(
              context.knobs.object.dropdown(
                label: 'show as',
                options: FolderLook.values,
                initialOption: FolderLook.tiles,
                labelBuilder: (l) => l.name,
              ),
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'nothing in it',
          builder: (context) =>
              _folder(context, (look) => FolderState(name: 'Letters', trail: _toTrips.take(1).toList(), look: look)),
        ),
        WidgetbookUseCase(
          name: 'a search that finds none',
          builder: (context) => _folder(
            context,
            (look) =>
                FolderState(name: 'Trips', trail: _toTrips.take(1).toList(), total: 7, query: 'passport', look: look),
          ),
        ),
        WidgetbookUseCase(
          name: 'being read',
          builder: (context) => _folder(
            context,
            (look) => FolderState(name: 'Trips', trail: _toTrips.take(1).toList(), loading: true, look: look),
          ),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'HomeView',
      useCases: [
        WidgetbookUseCase(name: 'the desktop lived with', builder: (context) => framed(phone, _home(_desktop))),
        WidgetbookUseCase(
          name: 'over a picture',
          builder: (context) => framed(phone, _home(_desktop, wallpaper: sampleWallpaper)),
        ),
        WidgetbookUseCase(name: 'a new desktop', builder: (context) => framed(phone, _home(_desktop.take(4).toList()))),
        WidgetbookUseCase(name: 'nothing on it', builder: (context) => framed(phone, _home(const []))),
        WidgetbookUseCase(
          name: 'every app',
          builder: (context) => framed(phone, _home(_desktop, page: HomeView.appsPage)),
        ),
        WidgetbookUseCase(
          name: 'an app searched for',
          builder: (context) => framed(phone, _home(_desktop, page: HomeView.appsPage, query: 'ca')),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'AddHereView',
      useCases: [
        WidgetbookUseCase(
          name: 'what can be added',
          builder: (context) => framed(
            phone,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                KTone.raised(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: KSpace.s16),
                    child: AddHereView(
                      folder: 'Documents/Desktop',
                      onNote: ignore,
                      onFolder: ignore,
                      onApp: ignore,
                      onFile: ignore,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'HomeSettingsView',
      useCases: [
        for (final (name, on) in [('transparency on', true), ('transparency off', false)])
          WidgetbookUseCase(
            name: name,
            builder: (context) => framed(
              phone,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  KTone.raised(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: KSpace.s16),
                      child: HomeSettingsView(transparency: on, onTransparency: ignore),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
    WidgetbookComponent(
      name: 'StorageAccessView',
      useCases: [
        WidgetbookUseCase(
          name: 'asking leave',
          builder: (context) => framed(phone, const StorageAccessView(onAllow: ignore)),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'FilesWindowView',
      useCases: [
        WidgetbookUseCase(name: 'the desktop folder', builder: (context) => _window(context, _desktopFolder)),
        WidgetbookUseCase(name: 'a folder on the desktop', builder: (context) => _window(context, _trips)),
        WidgetbookUseCase(
          name: 'nothing in it',
          builder: (context) => _window(context, (look) => FolderState(name: 'Letters', trail: _homeTrail, look: look)),
        ),
        WidgetbookUseCase(name: 'its sidebar shut', builder: (context) => _window(context, _trips, sidebarOpen: false)),
        WidgetbookUseCase(
          name: 'a note edited in its tile',
          builder: (context) => _window(
            context,
            (look) => _withEditing(_trips(look), 'Packing.md'),
            look: FolderLook.tiles,
            editor: NoteView(
              note: Note(id: 'packing', text: '# Packing\n\nPassports, adapter, the good walking shoes, sun cream'),
              active: true,
              onTextChanged: ignore,
              onColorChanged: ignore,
              onDelete: ignore,
              onClose: ignore,
            ),
          ),
        ),
      ],
    ),
  ],
);

Widget _folder(BuildContext context, FolderState Function(FolderLook look) state) {
  final look = context.knobs.object.dropdown(
    label: 'show as',
    options: FolderLook.values,
    initialOption: FolderLook.tiles,
    labelBuilder: (l) => l.name,
  );
  final choice = context.knobs.boolean(label: 'tiles or a list to choose', initialValue: true);
  return framed(phone, _view(state(look), onLook: choice ? ignore : null));
}

FolderView _view(FolderState state, {ValueChanged<FolderLook>? onLook, KSelection<String>? selection}) => FolderView(
  state: state,
  selection: selection,
  onOpen: ignore,
  onGo: ignore,
  onSearch: ignore,
  onLook: onLook,
  onArrange: ignore,
  onResize: ignore,
  onAdd: (_, _) async {},
  onRename: ignore,
  onMove: ignore,
  onMoveTo: ignore,
  onMoveInto: ignore,
  onTrash: ignore,
);

/// A folder with two items selected.
class _Choosing extends StatefulWidget {
  const _Choosing({required this.state});

  final FolderState state;

  @override
  State<_Choosing> createState() => _ChoosingState();
}

class _ChoosingState extends State<_Choosing> {
  final _selection = KSelection<String>()..addAll(['Packing.md', 'Tickets.pdf']);

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => framed(phone, _view(widget.state, selection: _selection));
}

/// The trail from the phone's storage down to Trips, on the desktop.
const _toTrips = [
  Crumb(name: 'Desktop', path: 'Documents/Desktop', folders: ['Letters', 'Recipes', 'Trips']),
];

DateTime _ago(Duration ago) => DateTime.now().subtract(ago);

FolderState _trips(FolderLook look) => FolderState(
  name: 'Trips',
  trail: _toTrips,
  look: look,
  entries: [
    FolderEntry(
      name: 'Lisbon',
      count: 42,
      contents: const [EntryMark.picture, EntryMark.picture, EntryMark.picture, EntryMark.text],
      modified: _ago(const Duration(days: 12)),
    ),
    TextEntry(
      name: 'Packing.md',
      title: 'Packing',
      excerpt: 'Passports, adapter, the good walking shoes, sun cream',
      modified: _ago(const Duration(hours: 3)),
    ),
    DocumentEntry(name: 'Tickets.pdf', detail: '2 pages', modified: _ago(const Duration(days: 15))),
    AppEntry(name: 'Departures.desktop', label: 'Departures', icon: KIcons.trainFront, swatch: KSwatchName.rose),
    AppEntry(name: 'Maps.desktop', label: 'Maps', icon: KIcons.map, swatch: KSwatchName.sage),
    PictureEntry(name: 'Harbour.jpg', image: const _Picture.harbour(), modified: _ago(const Duration(days: 20))),
    TextEntry(
      name: 'Itinerary.md',
      title: 'Itinerary',
      excerpt: 'Fri: train 08:14 · Sat: Belém · Sun: Sintra if dry',
      modified: _ago(const Duration(days: 1)),
    ),
  ],
);

FolderState _lisbon(FolderLook look) => FolderState(
  name: 'Lisbon',
  trail: const [
    Crumb(name: 'Phone', path: '', folders: ['Documents', 'Download', 'Music', 'Pictures']),
    Crumb(name: 'Documents', path: 'Documents', folders: ['Desktop', 'Notes']),
    ..._toTrips,
    Crumb(name: 'Trips', path: 'Documents/Desktop/Trips', folders: ['Lisbon', 'Porto 2024', 'Skye']),
  ],
  look: look,
  total: 42,
  entries: [
    for (var i = 1; i <= 12; i++)
      PictureEntry(
        name: 'IMG_20251${i.toString().padLeft(3, '0')}.jpg',
        image: i.isEven ? const _Picture.harbour() : const _Picture.field(),
        modified: _ago(Duration(days: 30 + i)),
      ),
    TextEntry(
      name: 'Places to eat in Alfama and Mouraria, from Joana.md',
      excerpt: 'Taberna da Rua das Flores; O Velho Eurico, book ahead',
      modified: _ago(const Duration(days: 40)),
    ),
  ],
);

/// An image drawn in code for tiles, since the Widgetbook ships no images of
/// its own.
class _Picture extends ImageProvider<_Picture> {
  const _Picture.field() : harbour = false;
  const _Picture.harbour() : harbour = true;

  final bool harbour;

  @override
  Future<_Picture> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_Picture key, ImageDecoderCallback decode) => OneFrameImageStreamCompleter(_draw());

  Future<ImageInfo> _draw() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    Paint paint(int argb) => Paint()..color = Color(argb);
    // klaku: a picture's own colours, not the design system's.
    if (harbour) {
      canvas.drawRect(const Rect.fromLTWH(0, 0, 160, 160), paint(0xFFF6F5F0));
      canvas.drawCircle(const Offset(48, 42), 14, paint(0xFFF5E6A3));
      canvas.drawRect(const Rect.fromLTWH(0, 90, 160, 70), paint(0xFF9DB8D3));
      canvas.drawPath(
        Path()
          ..moveTo(80, 90)
          ..lineTo(96, 48)
          ..lineTo(96, 90)
          ..close(),
        paint(0xFFFFFFFF),
      );
      canvas.drawPath(
        Path()
          ..moveTo(64, 93)
          ..lineTo(118, 93)
          ..lineTo(112, 106)
          ..lineTo(70, 106)
          ..close(),
        paint(0xFF33191F),
      );
    } else {
      canvas.drawRect(const Rect.fromLTWH(0, 0, 160, 160), paint(0xFFD3E4C8));
      canvas.drawCircle(const Offset(118, 35), 16, paint(0xFFF5E6A3));
      canvas.drawRect(const Rect.fromLTWH(0, 84, 160, 76), paint(0xFF8FB07A));
    }
    return ImageInfo(image: await recorder.endRecording().toImage(160, 160));
  }

  @override
  bool operator ==(Object other) => other is _Picture && other.harbour == harbour;

  @override
  int get hashCode => harbour.hashCode;
}

/// The size of a newly opened Files window on the desktop.
const _desk = Size(1024, 680);

Widget _window(
  BuildContext context,
  FolderState Function(FolderLook look) state, {
  bool sidebarOpen = true,
  FolderLook look = FolderLook.list,
  Widget? editor,
}) {
  final shown = context.knobs.object.dropdown(
    label: 'show as',
    options: FolderLook.values,
    initialOption: look,
    labelBuilder: (l) => l.name,
  );
  final frameless = context.knobs.boolean(label: 'frameless window', initialValue: true);
  final sidebar = context.knobs.boolean(label: 'sidebar open', initialValue: sidebarOpen);
  return framed(_desk, _SortedWindow(state: state(shown), frameless: frameless, sidebarOpen: sidebar, editor: editor));
}

/// A window whose table sorts when its headers are pressed.
class _SortedWindow extends StatefulWidget {
  const _SortedWindow({required this.state, required this.frameless, this.sidebarOpen = true, this.editor});

  final FolderState state;
  final bool frameless;
  final bool sidebarOpen;
  final Widget? editor;

  @override
  State<_SortedWindow> createState() => _SortedWindowState();
}

class _SortedWindowState extends State<_SortedWindow> {
  var _by = EntrySort.name;
  var _ascending = true;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    String key(Entry e) => switch (_by) {
      EntrySort.name => e.name.toLowerCase(),
      EntrySort.kind => e.kind,
      EntrySort.modified => e.modified?.toIso8601String() ?? '',
    };
    final entries = [...state.entries]
      ..sort((a, b) => _ascending ? key(a).compareTo(key(b)) : key(b).compareTo(key(a)));
    return FilesWindowView(
      folder: FolderState(
        name: state.name,
        trail: state.trail,
        entries: entries,
        total: state.total,
        look: state.look,
        query: state.query,
        sortBy: _by,
        ascending: _ascending,
        editing: state.editing,
      ),
      places: _places,
      editor: widget.editor,
      onOpen: ignore,
      onGo: ignore,
      onBack: ignore,
      sidebarOpen: widget.sidebarOpen,
      onSearch: ignore,
      onLook: ignore,
      onSort: (by, ascending) => setState(() {
        _by = by;
        _ascending = ascending;
      }),
      onArrange: ignore,
      onResize: ignore,
      onAdd: (_, _) async {},
      onRename: ignore,
      onMove: ignore,
      onMoveTo: ignore,
      onMoveInto: ignore,
      onTrash: ignore,
      onEject: ignore,
      onKeep: ignore,
      onUnkeep: ignore,
      onClose: widget.frameless ? ignore : null,
      onBeginMove: widget.frameless ? ignore : null,
      onBeginResize: widget.frameless ? ignore : null,
    );
  }
}

/// The trail above a folder in a Linux home folder.
const _homeTrail = [
  Crumb(name: 'Home', path: '~', folders: ['Desktop', 'Documents', 'Downloads', 'Music', 'Pictures']),
];

const _places = [
  Place(name: 'Desktop', path: '~/Desktop', kind: PlaceKind.desktop, count: 9),
  Place(name: 'Documents', path: '~/Documents', kind: PlaceKind.documents),
  Place(name: 'Pictures', path: '~/Pictures', kind: PlaceKind.pictures),
  Place(name: 'Music', path: '~/Music', kind: PlaceKind.music),
  Place(name: 'Downloads', path: '~/Downloads', kind: PlaceKind.downloads),
  Place(name: 'Trash', path: 'trash:', kind: PlaceKind.trash),
  Place(name: 'Trips', path: '~/Desktop/Trips', kind: PlaceKind.folder),
  Place(name: 'Letters', path: '~/Documents/Letters', kind: PlaceKind.folder),
  Place(name: 'Sandisk 32 GB', path: '/run/media/sandisk', kind: PlaceKind.device, removable: true),
];

/// A typical desktop folder in everyday use.
final _desktop = <Entry>[
  TextEntry(
    name: 'Groceries.md',
    title: 'Groceries',
    excerpt: 'Oat milk, lemons, rice, something for Friday',
    modified: _ago(const Duration(minutes: 40)),
  ),
  PictureEntry(name: 'Allotment.jpg', image: const _Picture.field(), modified: _ago(const Duration(days: 70))),
  const FolderEntry(
    name: 'Trips',
    count: 7,
    contents: [EntryMark.picture, EntryMark.text, EntryMark.document, EntryMark.app, EntryMark.picture, EntryMark.text],
  ),
  const AppEntry(name: 'Phone.desktop', label: 'Phone', icon: KIcons.phone, android: 'org.example.phone/.Phone'),
  const AppEntry(
    name: 'Messages.desktop',
    label: 'Messages',
    icon: KIcons.messageSquare,
    android: 'org.example.messages/.Messages',
    count: 2,
    swatch: KSwatchName.rose,
  ),
  const AppEntry(
    name: 'Camera.desktop',
    label: 'Camera',
    icon: KIcons.camera,
    android: 'org.example.camera/.Camera',
    swatch: KSwatchName.lilac,
  ),
  const AppEntry(name: 'Notes.desktop', label: 'Notes', icon: KIcons.stickyNote, swatch: KSwatchName.butter),
  DocumentEntry(name: 'Lease 2026.pdf', detail: '3 pages', modified: _ago(const Duration(days: 17))),
];

FolderState _desktopFolder(FolderLook look) =>
    FolderState(name: 'Desktop', trail: _homeTrail, entries: _desktop, look: look);

/// The phone's apps, by name. Phone, Messages and Camera are already on the
/// desktop.
const _apps = [
  InstalledApp(id: 'org.example.calculator/.Calculator', label: 'Calculator'),
  InstalledApp(id: 'org.example.calendar/.Calendar', label: 'Calendar'),
  InstalledApp(id: 'org.example.camera/.Camera', label: 'Camera'),
  InstalledApp(id: 'org.example.clock/.Clock', label: 'Clock'),
  InstalledApp(id: 'org.example.maps/.Maps', label: 'Maps'),
  InstalledApp(id: 'org.example.messages/.Messages', label: 'Messages'),
  InstalledApp(id: 'org.example.music/.Music', label: 'Music'),
  InstalledApp(id: 'org.example.phone/.Phone', label: 'Phone'),
  InstalledApp(id: 'org.example.podcasts/.Podcasts', label: 'Podcasts'),
  InstalledApp(id: 'org.example.weather/.Weather', label: 'Weather'),
];

Widget _home(List<Entry> entries, {int page = 0, String query = '', ImageProvider? wallpaper}) => HomeView(
  state: HomeState(
    desktop: FolderState(name: 'Desktop', entries: entries),
    query: query,
    wallpaper: wallpaper,
    apps: [
      for (final app in _apps)
        if (app.label.toLowerCase().startsWith(query)) app,
    ],
  ),
  initialPage: page,
  onOpen: ignore,
  onLaunch: ignore,
  onSearch: ignore,
  onPin: ignore,
  onArrange: ignore,
  onResize: ignore,
  onRecolour: ignore,
  onRename: ignore,
  onMove: ignore,
  onTrash: ignore,
  onAdd: (_, _) async {},
  onSettings: ignore,
);

/// [state] with [name] being edited in its tile.
FolderState _withEditing(FolderState state, String name) =>
    FolderState(name: state.name, trail: state.trail, entries: state.entries, look: state.look, editing: name);

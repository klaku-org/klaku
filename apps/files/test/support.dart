import 'package:klaku_files/views.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_ui/testing.dart';

/// A folder on the desktop, as the tests draw it: one of each kind of thing.
FolderState trips({FolderLook look = FolderLook.tiles}) => FolderState(
  name: 'Trips',
  trail: const [
    Crumb(name: 'Desktop', path: 'Documents/Desktop', folders: ['Letters', 'Recipes', 'Trips']),
  ],
  look: look,
  entries: [
    FolderEntry(
      name: 'Lisbon',
      count: 42,
      contents: const [EntryMark.picture, EntryMark.picture, EntryMark.text],
      modified: _ago(days: 12),
    ),
    TextEntry(
      name: 'Packing.md',
      title: 'Packing',
      excerpt: 'Passports, adapter, the good walking shoes, sun cream',
      modified: _ago(hours: 3),
    ),
    DocumentEntry(name: 'Tickets.pdf', detail: '2 pages', modified: _ago(days: 15)),
    const AppEntry(name: 'Departures.desktop', label: 'Departures', icon: KIcons.trainFront, swatch: KSwatchName.rose),
    const AppEntry(name: 'Maps.desktop', label: 'Maps', icon: KIcons.map, swatch: KSwatchName.sage),
    PictureEntry(name: 'Harbour.jpg', modified: _ago(days: 20)),
    TextEntry(
      name: 'Itinerary.md',
      title: 'Itinerary',
      excerpt: 'Fri: train 08:14 · Sat: Belém · Sun: Sintra if dry',
      modified: _ago(days: 1),
    ),
  ],
);

DateTime _ago({int days = 0, int hours = 0}) => screenTime.subtract(Duration(days: days, hours: hours));

/// What is on a desktop lived with.
FolderState desktop() => FolderState(
  name: 'Desktop',
  trail: const [
    Crumb(name: 'Home', path: '~', folders: ['Desktop', 'Documents', 'Downloads']),
  ],
  entries: [
    TextEntry(
      name: 'Groceries.md',
      title: 'Groceries',
      excerpt: 'Oat milk, lemons, rice, something for Friday',
      modified: _ago(hours: 1),
    ),
    const FolderEntry(
      name: 'Trips',
      count: 7,
      contents: [EntryMark.picture, EntryMark.text, EntryMark.document, EntryMark.app],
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
    DocumentEntry(name: 'Lease 2026.pdf', detail: '3 pages', modified: _ago(days: 17)),
  ],
);

/// The desktop as home, and the apps installed, Phone and Messages
/// among them on the desktop already.
HomeState home() => HomeState(
  desktop: desktop(),
  apps: const [
    InstalledApp(id: 'org.example.camera/.Camera', label: 'Camera'),
    InstalledApp(id: 'org.example.clock/.Clock', label: 'Clock'),
    InstalledApp(id: 'org.example.maps/.Maps', label: 'Maps'),
    InstalledApp(id: 'org.example.messages/.Messages', label: 'Messages'),
    InstalledApp(id: 'org.example.phone/.Phone', label: 'Phone'),
    InstalledApp(id: 'org.example.weather/.Weather', label: 'Weather'),
  ],
);

const places = [
  Place(name: 'Desktop', path: '~/Desktop', kind: PlaceKind.desktop, count: 7),
  Place(name: 'Documents', path: '~/Documents', kind: PlaceKind.documents),
  Place(name: 'Downloads', path: '~/Downloads', kind: PlaceKind.downloads),
  Place(name: 'Trash', path: 'trash:', kind: PlaceKind.trash),
  Place(name: 'Trips', path: '~/Desktop/Trips', kind: PlaceKind.folder),
  Place(name: 'Sandisk 32 GB', path: '/run/media/sandisk', kind: PlaceKind.device, removable: true),
];

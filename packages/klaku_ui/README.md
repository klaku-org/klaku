# klaku_ui

The Klaku design system: tokens, a theme and components for every Klaku app,
desktop and phone, built on Flutter's widgets layer. Nothing here imports
Material or Cupertino, and `test/foundation_test.dart` keeps it that way.

```dart
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() => runApp(const KlakuApp(id: 'files', title: 'Klaku Files', home: FilesPage()));
```

`KlakuApp` (package:klaku_app) is an app's root: this package's `KApp`,
open to agents, in the system's accent and contrast. The design system
itself does no I/O.

Its Widgetbook, `widgetbook/`, shows every component in every state, under
the theme, contrast, density, accent, language, direction and text size
chosen in its bar, with knobs to change a component as it is drawn:
`flutter run -d linux` (or `-d chrome`) from there. A use case is one
function in its `lib/main.dart`, and `test/widgetbook_test.dart` opens
every one.

## The look

Type-led, flat and square, on a grid.

- **Type is the chrome.** A screen is headed by a large, light word
  (`KPageTitle`, "notes") rather than a toolbar; a note's title is set large
  and light too. Chrome's own words are lower case (`new`, `search`); what a
  person wrote never is.
- **Everything on the grid.** Screens are set on columns (`KLayoutGrid`: 4
  on a phone, 8 on a tablet, 12 wider) inside a margin, and every line
  height, row and control height falls on a 4px baseline, so what sits side
  by side lines up. `KGrid` places things on the columns;
  tiles are what it places most. Grids, tiles and type are the foundation;
  the rest is built on them.
- **Flat, ruled, square.** Hairline rules divide; shadows are for what
  floats (a window, a dialog, a menu) and nothing else. Corners are square
  everywhere: flat blocks of muted colour on the grid, their edges meeting
  the gutters cleanly. Square is what makes Klaku look like itself; the
  muted swatches and warm ground keep it from looking harsh.
- **Warm neutrals, one accent.** Off-white and near-black, not white and
  black. The accent (a blue) marks what is selected, focused or primary;
  danger is its only other colour. Seven muted swatches are for what people
  colour themselves.
- **Dense where there is a mouse.** Compact on the desktop, comfortable on a
  phone, where nothing to touch is under 48px.
- **One left edge.** A screen's title, its plain rows' words and its tiles'
  edges start at the layout grid's margin; the rules between plain rows,
  and under a header, run the full width. Colour that marks a row is a
  strip on the window's edge (`KListRow.accent`), outside that column, never
  an indent; a row's date leads its second line rather than taking a column.
- **Filled with colour, a tile; plain, ruled.** Whatever is filled with
  colour is a tile: set on the grid a gutter apart, with a control's
  corners, as keys, app tiles and a coloured note's row are. Hairlines are
  for plain rows of words, and what is pressed among them is a patch inset
  from the edges, as a menu's items are. A row of one line, a name alone,
  sets it large and light; a row of two keeps it light
  a size down (`name`) over a small muted line, size and ink carrying the
  order rather than weight. `KList` sets
  rows either way: tiles
  a gutter apart inside a margin all round, plain rows ruled from the
  header down. No screen spaces its own rows.
- **A header is one line.** A screen, a window or a dialog is headed by one
  band: back where the screen was opened from another, the title, and then
  its actions as icon buttons, close last, all on the title's line, and no
  count beside the title (a count goes on what it counts).
  `KPageTitle(actions:)` gives as much room above as at the sides and hangs
  the buttons so the last icon ends on the margin. Nothing in a header hides
  until hovered, and no bar above the title holds only a close.
- **One screen, any shape.** An app gives a screen its parts once (`AppScreen`
  in `klaku_window`: title, back, search, the one thing it makes, View and
  More, close, places) and the screen lays them out. Input decides where
  they go and how big: under a finger, the title's line on top and, at the
  foot by the thumb, search beside the one thing to make, a filled
  `KIconButton(primary:)` in a `KFootBar`; under a pointer, the window's one
  bar across the top in a fixed order (places' toggle, back and forward,
  where the screen is, search, make, View, More, close) and nothing at the
  foot. Width decides how much fits beside what: under 600 the trail folds
  into a menu on the screen's name, the title stays in the bar, search is
  a button and the places open over the content; from 600 the trail is
  whole, search a field, the title heads the content and the places are
  shut until asked for; from 1024 the places are open beside it. A small
  window is not a phone: it keeps its pointer, back and forward, close and
  hover, and loses only room. How a screen shows (tiles or list, sort) is
  one View menu by the title, its groups headed (`KMenuHeading`), never a
  row of its own.
- **Two cases, by what a label is.** What the app calls a screen, a step or
  an empty one is lower case: "notes", "no words yet". A name keeps its
  own: "Trips". Everything pressed or read in a row is sentence case:
  "Turn on", "Add", "Change". An ellipsis only on a menu item that asks for
  more before it acts.
- **One kind of command per place.** A header's actions are icon buttons
  named by tooltips. `KCommandBar`, labelled commands along the foot, is for a screen with more commands than a header holds;
  a screen uses one or the other, not both.
- **Tiles: flat blocks of colour.** `KTile` is the block itself, a swatch's
  paper (or a fill from the theme) to press, with no layout of its own: a
  key, a folder, anything tiled. `KAppTile` is a tile on it for what
  opens: its name at its foot on the left, an icon or something live, a
  count; given no swatch, it takes the one nearest its icon's colour
  (`KPictureSwatch`), so another app's tile is coloured as its icon is,
  still one of the swatches. Both are set on `KGrid`, in four sizes, in square cells for a start screen, in rows of a set height for a
  keypad.
  A start screen is a `KTileBoard`: tiles where they were put, holes and
  all (`KTileLayout`, one per count of columns).
  Its cells keep a phone's size (`KTileBoard.cell`): a wider board has
  more columns of them, not smaller ones, so a small tile's name fits.
  Held, a tile lifts; set down on others, it pushes them down; a row left
  empty closes up, and nothing else moves to fill a hole.
  A tile shows something live only where the app has it to show, and
  changes in place: tiles that flipped and slid drew the eye to all of them
  at once.
- **Keys: an instrument of tiles.** `KKeys` sets keys close on the grid,
  `KLayoutGrid.tight` apart, as a keyboard or a keypad: letters on the
  sunken surface, functions on the canvas, what finishes in the accent. It
  is touched as one surface, as a phone's keyboard is: a finger between
  keys presses the nearest, one sliding presses the next, a key is pressed
  as it lifts, and a pressed key fills with the accent.
  Keys never take the focus from the field typed into.
- **Where you are, at the top.** A screen inside others, a folder in
  folders, keeps its title large and sets the places above it small over
  it (`KPageTitle(trail:)`), in the same place from one to the next, as
  every file manager pins its path. Each step goes back; the chevron after
  it opens what is in it, to go sideways. Names people gave keep their
  case: only chrome is lower case. On a desktop, places go down a window's
  side (`KSidebar`); on a phone, back on the title's line goes up one, and
  the first screen is the places.
- **A window with a sidebar spends one line on chrome,**
  The top is one band across: over the sidebar, its head
  (`KSidebar(header:)`) with the `KSidebarToggle`; over the page, a bar of
  the same height on the page's own ground, no rule under it: back,
  forward, the trail ending in the place itself (`KTrail(here:)`), then
  search, the page's few commands, and close last. Both are the strip the
  window moves by. Their end icons sit as far in from the window's edges
  as the sidebar's own (`WindowBar(iconInset: KSidebar.iconInset)`): the
  chrome follows the window, the page its measure. The page's large title
  is the first thing under the
  bar (`KPageTitle(underBar:)`), not chrome: it scrolls away with what it
  heads (`KTable(lead:)`, or first in the scroll), and the page is set in a centred measure (`KMeasure`) on a
  wide window. Shut, the sidebar slides away
  (`KSidebarPage(open:)`) and its toggle goes first in the bar, in the
  same place.
- **Pivots for views of one thing.** `KPivot` sets views side by side under
  large, light, lower-case headers that run off the window's edge, the
  shown one in the ink and underlined; a swipe, a
  header pressed or the arrow keys move between them, and a screen reader
  hears tabs.
- **Pages a swipe apart.** `KPager` is what is under a pivot, and under any
  few pages swiped between (a home's desktop and its apps): the pages
  beside the one shown are built before a swipe reaches them, and every
  page is kept once built, so a swipe only moves them and each keeps its
  scroll. `KPagerController.show` goes to a page as the system moves. Use
  it rather than a `PageView`.
- **A picture behind a screen.** `KWallpaper` puts someone's picture
  behind a home or a desktop, its page drawn clear over it (`KPage`'s
  `background`). Words go at the top and foot, where the page's colour lies
  over the picture; what is between draws on its own fills: tiles, stained
  glass over it (their swatch at half over the picture blurred); a page to
  read, such as every app, on `KFrosted`: the picture blurred behind it and
  the page's colour over that. Over pages,
  it drifts by their `position`. Where the picture comes from is the app's,
  by platform: on Android, the system's wallpaper.
- **A window can be see-through.** `KApp`'s `seeThrough` says the window
  is clear where nothing is drawn; then it is not filled, and `KFrosted`
  over no picture lets the desktop through under more of its colour.
  Flutter cannot see behind its window, so the blur is the compositor's:
  `KlakuApp(seeThrough: true)` asks `klaku_window` for it
  (`AppWindow.makeSeeThrough`), which makes the window clear only where
  the compositor blurs (Wayland's ext-background-effect-v1; not GNOME),
  and leaves it opaque elsewhere. A `KSidebar` is frosted so, on its
  sunken ground; `KSidebarPage` lays a window out with one, clear behind
  the sidebar alone and solid beside it.
- **Transparency is the person's.** `KTransparency`, which `KApp` sets
  from its `transparency`, says whether surfaces may be see-through, as
  Windows' "Transparency effects" and Apple's "Reduce transparency" do;
  high contrast turns it off. Off, `KFrosted` is the page's colour and a
  tile its swatch, solid.
  `KlakuApp` sets it from Klaku's own settings, shared by every app.
- **Window controls:** `KCaptionButton`, Windows' 46×32 caption buttons, is
  for a title bar that draws window controls in the Windows way; a window
  headed by a `KPageTitle` closes from its header instead.
- **For everyone:** tooltips naming every icon, a keyboard focus ring on
  everything focusable (shown for the keyboard, not after a click), contrast checked by
  test, hover states for a pointer, reduced motion respected.

The typeface is Hanken Grotesk, 300 to 700 (the site uses it too), and
Geist Mono for code; icons are
Lucide, as `KIcons`.

## Layers

| | | |
|---|---|---|
| `tokens/` | Plain Dart: colour worked out, and written out | OKLCH, `resolveRoles`, `KHues`, the export |
| `foundation/` | Tokens, no widgets | `KScheme`, `KColors`, `KSwatches`, `KTypography`, `KSpace`, `KLayoutGrid`, `KRadius`, `KMotion`, `KDensity`, `KShadows`, `KIcons` |
| `theme/` | Tokens handed down | `KlakuThemeData`, `KlakuTheme`, `AnimatedKlakuTheme`, `KTone` |
| `app/` | The root | `KApp`, `KlakuDefaults`, `KPageRoute`, `KRoutePage`, `KScrollBehavior` |
| `interaction/` | Behaviour, no look | `KPressable`, `KFocusRing`, `KRovingGroup` |
| `components/` | What apps use | below |

**Components:** `KSurface`, `KButton`, `KIconButton`, `KCaptionButton`, `KCommandBar` and
`KCommandButton`, `KCheckbox`, `KSwitch`, `KSegmented`, `KSwatchPicker`,
`KTextField` (Ctrl+. or Ctrl+; opens the emoji at the caret), `KEmojiPicker`
(Unicode's emoji in their groups, the recent first, skin tones held; `KEmoji`,
`KEmojiGroup`, `KEmojiMemory`), `KListRow`, `KPageTitle`, `KSectionLabel`, `KDivider`,
`KGrid`, `KGridCell`, `KSpan`, `KGridOverlay`, `KKeys` with `KKey`, `KTile`, `KAppTile` and `KAppIcon` (an icon, or a
picture tinted or as it ships), `KTileBoard` (with `KTileBoardController`,
over a `KTileLayout` of `KTilePlace`s), `KPivot` over `KPager` (with
`KPagerController`),
`KMenuAnchor` (with `KMenuItem`, `checked` for one of a choice, `KMenuDivider`, `KMenuSection`,
`KMenuController`), `KTooltip`, `KDialog` with `showKDialog` and
`showKConfirm`, `KPage`, `KNarrowest`, `KReachScroll`, `KList`, `KTimeAgo`,
`KToday` (the time large and the day under it, for a home screen or a
desktop), `KWallpaper` (a picture behind a whole screen), `KFrosted`
(a surface over it, frosted, or solid where `KTransparency` is off) and
`KQrCode` (dark on the light page in either scheme, so any camera reads it);
feedback: `KToast` (with `showKToast`, one at a time in `KToasts`, the
layer over the navigator that `KApp` sets, so a toast is over a dialog),
`KMessage`, `KProgress` (running dots where how far is not known, shown only once `KMotion.waitDelay` has passed), `KEmpty`, `KBadge`, each of a `KIntent` (neutral, accent, danger)
where it has one. Inputs: `KRadioGroup` (its mark round, the
one thing that is not square: a square one reads as a checkbox),
`KSlider`, `KSelect`, `KSearchField`, `KLink`. Containers: `KToolbar` (one Tab stop),
`KPopover`, `KSplitView` (its rule dragged, or moved by the arrows),
`KSheet` by `showKSheet` (rising from the foot under a finger, by its opener
under a mouse). Files and places: `KPageTitle(trail:)` with `KCrumb`s
(`KTrail`: the places above, each a way back, its chevron a menu of what is
in it; with `here`, ending in the place itself, for a window's bar),
`KSidebar` (places down a window's side, one Tab stop, icons when narrow,
a `header` band over them) in a `KSidebarPage` (`open`, with a
`KSidebarToggle`), `KMeasure` (a page's content centred, no wider than a
reading measure), `KFileTile` (a picture, a text, a folder, a document) and
`KFileIcon`, `KTable` (columns sorted and widened, rows dragged and dropped
on), `KSelection` with
`KSelectionBar` (things chosen to act on together; `KTile`, `KAppTile` and
`KListRow` take `checked`), `KDraggable` and `KDropTarget`, `KFootBar` (search and the
one thing to make, within a thumb's reach), and `KTileBoard(onHoldHole:)`.

**Patterns** (`lib/src/patterns`), what apps were each building for
themselves: `KSetting` (a setting whose control goes under its name),
`KStep` (a step of setting something up, numbered, done or not),
`KConfirmInline` (a question asked in place, where a dialog is too
much), `KField` (a label over a control, help or an error under it), `KAsk`
(a screen asking leave before an app can work: storage, for files). Undo
is a `KToast` with an action; an empty screen a `KEmpty`; one waiting a
`KProgress`; one that failed a `KMessage` of danger.

**Words:** every word the design system shows or a screen reader hears is
`KLocalizations`', in English and German, which `KApp` gives every app.
They are messages in `lib/l10n`'s ARB files (`klaku_en.arb`, its
descriptions and placeholders, and `klaku_de.arb`), generated by
`flutter gen-l10n` (`l10n.yaml`) into `lib/src/l10n/generated`;
`KLocalizations` reads them, keeping its English fallback, and puts
together what needs more than a message (a shortcut's keys, a date, a
time gone by). `test/strings_test.dart` (`testStrings`, which every app
with words runs too) fails if what is checked in is not what the ARB
files generate, or a message has no German.
Lower case is chosen a word at a time in each language, never made by
`toLowerCase`: chrome's `search` is `Suche` in German, a noun. A right to
left sheet (`specimen_rtl`) holds the mirroring. `agoOf` counts a time
gone by, and each language words it;
**Words:** `timeAgo` says how long ago a time was ("Just now", "5 minutes
ago", "Yesterday", "3 weeks ago"), for every app to say it the same way;
`KTimeAgo` draws it and keeps it current, on one timer for all of them.

## Tokens

There are no component tokens; a component reads roles. Read them with
`KlakuTheme.of(context)`.

- **Colour is worked out, not written down** (`lib/src/tokens`, plain
  Dart). A `KScheme` is light or dark, at normal or high contrast, with an
  accent (Klaku blue unless given one). Grounds are set by lightness in
  OKLCH; everything drawn on them is solved for the contrast it must reach:
  rules 1.22:1, faint ink 2:1, edges 3:1, muted text, links and focus
  4.5:1 on every ground (high contrast: 1.6, 3, 4.5, 7). So any accent, on
  any ground, holds; `test/colour_test.dart` sweeps hues, schemes and
  tones to prove it.
- **Colour roles** (`KColors`): `background`, `surfaceSunken`,
  `surfaceRaised`, `canvas`; `ink`, `inkMuted`, `inkFaint`; `rule`,
  `ruleStrong`; `accent`/`onAccent`/`accentInk`/`accentSubtle`;
  `danger`/`onDanger`/`dangerInk`/`dangerSubtle`; `focus`, `selection`,
  `scrim`, `inverse`/`onInverse`. The `…Ink` roles are for text on the
  background, the plain ones for fills.
- **Tones** (`KTone.sunken`, `.raised`, `.inverse`, `.swatch(name)`) set a
  subtree on another ground, every role solved again on it: what is inside
  needs no telling what it sits on.
- **Out of Flutter:** `dart run tool/tokens.dart` writes the colours as
  Design Tokens (`tokens/`, DTCG 2025.10) and as klaku.org's
  `site/src/css/tokens.css`; `test/tokens_test.dart` fails when they are
  stale.
- **State** is a wash of the colour drawn on a control, from
  `colors.stateLayer(states, on: ink)`: 7% hovered, 12% pressed. It reads on
  any fill, a swatch's included.
- **Swatches** (`KSwatchName`: butter, sage, rose, lilac, sky, stone,
  graphite) each give `paper`, `ink`, `inkMuted` and `rule`, from the
  `colors` of their tone, and `mark`, the colour stronger, for a strip or a
  dot. They turn dark with the theme.
- **Type** (`KTypography`, from the table `kTypeScale` in `lib/src/tokens`),
  size/weight/line: `hero` 112/300/112, `display` 40/300/44, `title`
  24/300/28, `headline` 20/600/28, `strong` 15/600/20, `body` 15/400/24,
  `bodySmall` 13/400/20, `label` 14/500/20 (a control's own words), `item`
  14/400/20 (words chosen or typed in a control), `caption` 12/400/16 with
  tabular figures, `micro` 11/500/16, and `mono` 13/400/20 in Geist Mono.
  Every line is a whole number of the baseline. Styles carry no colour.
- **Prose** (`typography.prose(size)`): what a person wrote, at the size
  they chose: headings 1.4, 1.2 and 1.05 times it, bold; code 0.9 times, in
  Geist Mono; colours from roles (markup `inkFaint`, quotes `inkMuted`,
  links underlined in `ruleStrong`, code on `surfaceSunken`).
- **Text scale** follows the system, through `KTextScaler`: body text grows
  as asked, type of 64px and more by half as much, so at 200% a heading is
  still a heading and a clock still fits.
- **Space** is a 4px grid named by size: `KSpace.s4` … `KSpace.s48`. Lines
  are `KStroke`: a 1px hairline, a 1.5px control edge, a 2px focus ring.
- **The layout grid** (`KLayoutGrid.of(context)`) is the one for the room a
  subtree is laid out in, not the screen's: every app sets a `KLayoutScope`
  at its root, and a window or a pane sets its own, as the web desk's
  windows do. It has `columns`, the `gutter`
  between them (8px on a phone or a narrow window, 16px wider), the `margin`
  from the edge, always two gutters, and the 4px `baseline`. Density sets
  hit sizes and control heights, not the page's spacing.
  `KLayoutGrid.tight`, 4px, is the gutter between the parts of one
  instrument, such as a keypad's keys. `KGrid` takes the columns and
  gutter by default; its rows are square, fill the height, are an extent,
  or size to their content; an item that does not say its span takes as
  many columns as its `itemWidth` needs. `KSpan` makes anything a number of
  columns wide, `KNarrowest` keeps a screen from being squeezed below
  `KLayoutGrid.narrowest`, and `KGridOverlay` draws the grid over a screen,
  to check it.
- **Density** (`KDensity.compact`, `.comfortable`) sets control heights,
  icon size, row padding and the least hit size. `KApp` picks it by
  platform; `KDensityScope` sets a subtree at another: a compact toolbar on
  a phone's page.

## Writing a component

1. A press that may take a while returns its future from `onPressed`
   (`KPressCallback`): `KButton`, `KIconButton` and `KCommandButton` take
   no second press while it runs, show running dots past
   `KMotion.busyDelay`, and are heard as working. A control of its own does
   this with `KAsyncPress`.
1. Build anything pressed that is a patch of colour on `KSurface`: a fill
   and an ink, washed when hovered or pressed, tinted when selected, ringed
   for the keyboard, faded when disabled. `KButton`, `KIconButton`,
   `KCommandButton`, `KListRow`, `KTile`, the toggles, `KCaptionButton` and
   `KMenuItem` are each one, with only what is
   their own added. Under it is `KPressable`, the behaviour alone: hover,
   press, Tab focus, Enter and Space, a right click or long press for a
   menu, semantics, and the 48px hit area under a finger. Where a control
   is pressed over more than its patch, as a checkbox is over its label,
   wrap it in `KPressable` and draw the patch with `KSurface.part`, from
   its `states`. `fillFor` and `inkFor` give colours that are more than a
   wash, and `focusAsHighlight` lights items the arrow keys move through.
2. Take every colour from the theme's roles, every size from `KSpace`,
   `KRadius` and `KDensity`, and every duration from `KMotion.of(context)`.
   A literal colour or size in a component is a token missing.
3. On `KPressable` directly, show focus with
   `KFocusRing(visible: states.isFocused)`; disabled is
   40% opacity.
4. Take and pass on `semanticIdentifier`: a name for the control that holds
   from frame to frame (`key.7`), which apps give what matters, for tests
   and for agents (`klaku_agent`), which act through the semantics tree.
   `test/contract_test.dart` fails a component that is pressed or changed
   and takes none, or puts it on a node with nothing to do. A group a
   choice is made in (segments, swatches) is one Tab stop, the arrows
   choosing: build it on `KRovingGroup`. What must not take the focus from
   a field (a key, a suggested word) is `takesFocus: false`. A
   screen reader must be able to do whatever a finger can: a field's tap
   focuses it, as `KTextField`'s does.
5. Every word it shows or a screen reader hears is a `KLocalizations`
   getter, a message in both ARB files of `lib/l10n`. Coloured, it sets what is in it on a
   tone (`KTone`) rather than taking colours. It mirrors right to left.
6. Add it to a golden sheet in light and dark (`test/goldens_test.dart`'s
   specimen, or a sheet of its family), to `test/contract_test.dart`'s
   table if it is pressed or changed, and to the Widgetbook, which is
   klaku.org/design; give its behaviour a test. Then `flutter test
   --update-goldens` here and in the apps, and look at every sheet.

Flutter's unstyled widgets do the hard parts: `RawMenuAnchor` (menus),
`RawTooltip`, `RawDialogRoute`, `EditableText` with
`TextSelectionGestureDetectorBuilder` (fields), `FocusableActionDetector`,
`OverlayPortal`. Build on those before building anew.

## Tests

`flutter test` from here: the import rule (`foundation_test.dart`); every
colour pair in every scheme, tone and a sweep of accents
(`colour_test.dart`); the tokens written out up to date (`tokens_test`);
every interactive component named for agents on the node acted on
(`contract_test`); behaviour, by family; the words in both
languages (`words_test`); and goldens of every component in light, dark,
touch and right to left. Goldens are drawn on Linux; tests load the real
fonts (`package:klaku_ui/testing.dart`), where `testAppRules` is too: the
rules each app's `test/layering_test.dart` holds it to: views that reach
no view model, page, data or platform; no colour, size or duration of its
own (`apps_rules_test` holds klaku_window to that); no word written into
its UI code rather than its ARB files; no asking which platform this is
outside its services and views; and no platform channel written by hand. The test renderer draws shadows without blur, so they show as
hard bands there.

## Icons

`KIcons` is generated from Lucide by `tool/generate_icons.dart`, which also
says how to take a new Lucide. It names only glyphs the font has, and is
marked `@staticIconProvider`, so a release build keeps only the icons an app
uses (a few KB of the font for an app). Lucide draws a 2px stroke; it cannot be
made finer in a font.

## Decisions

- **Dart is the source of truth** for colour, type and space: typed,
  tested and computed. `tool/tokens.dart` writes them out as DTCG JSON and
  as the site's CSS, and `tokens_test` fails when those are behind.
- **Components choose meaning, not looks.** Their styles are private; an
  app says what a control is for (emphasis, intent, tone) and never
  restyles one.
- **The accent follows the system's**, falling back to Klaku blue, and is
  held to the same contrast as Klaku's own.
- **The behaviour layer is our own.** A headless library was tried and
  declined: its controls own their semantics node and take no identifier,
  so an agent naming `key.7` would press nothing.
- **Styles stay inside each component**, reading roles, until a second
  preset (the desktop) needs a style layer of its own.

## Not yet

- Components not yet built, as no app needs them: a date picker, a tree,
  a menubar, a number field, data colours for charts. A design-tool
  library from the tokens is still to come.
- The files components are used by Klaku Files; still to come are
  reordering a sidebar's section and resizing a table's column from the
  keyboard. A tile let go into another (`KTileBoard.onDropInto`) is not
  dragged again while arranging, until held again; in Files it has left the
  board.
- `KPivot` has been used with one view; with several, try how the headers
  scroll and where a swipe past the last one goes.
- `KTextField`'s selection handles and toolbar on a phone are not yet
  tried on a device, and it has no magnifier.
- A web build warns that Cupertino's icon font is missing. Nothing here or
  in the apps uses it, and the build completes; it comes from Flutter's
  constant scan.

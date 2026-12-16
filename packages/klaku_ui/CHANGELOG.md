# Changelog

What changed in the design system, for the apps that draw with it. Newest
first.

## A tile into a folder

- **`KTileBoard.onDropInto`** and **`canDropInto`**: a tile held over one
  that takes it, as a folder's tile takes a file's, rings it in the accent
  while nothing else makes way; let go, it goes in rather than being
  arranged.

## Asking leave

- **`KAsk`**, a pattern: a screen asking leave before an app can work,
  its question large and light, the reason under it, one primary button.
  Notes asks for storage with it, and Files does.

## Rows dragged

- **Back closes a menu open** (`KMenuAnchor`), as Escape does, and only
  then leaves the page: a menu is not a route, and back used to leave the
  page under it.
- **`KSelection.extendTo`** chooses everything from the last thing ticked
  to the one pressed, as Shift with a click does.
- **`KTable.dragDataOf`** picks a row up as a `KDraggable`, to drop on a
  `KDropTarget`, a sidebar's place or a trail's step; **`onDropOn`** and
  **`canDropOn`** let a row take what is dropped on it, as a folder's row
  takes files.

## A name leads its row

- **A two-line `KListRow` sets its name large and light**, the new
  **`name`** style (18px, weight 300), over its line in `caption`, rather
  than a strong title over a subtitle: size and ink carry the order, as in
  Metro's lists. Two lines sit closer (half the row padding) and
  everything in the row is centred on it. **`KSetting`** sets its name and
  description the same way, so a settings screen reads as one list.
- **`showKSheet`'s title** is the new **`heading`** style (32px, weight
  300), a size under a page's title, as large and light as a sheet's
  head should be.

## The time, and app tiles chosen

- **`KToday`**: the time as large as type is set and the day under it,
  kept current, for the top of a home screen or a desktop; the launcher's,
  made the design system's for Files' home. The day is
  **`KLocalizations.day`**: `monday 14 december`, `Montag, 14. Dezember`.
- **`KAppTile.checked`**: an app's tile is ticked as a file's is, among
  things chosen; its count gives the tick its corner while it is.

## Loading waits a moment

- **`KProgress` not known waits `KMotion.waitDelay`** (a second) before
  it shows, holding its place, so what loads quickly never flashes a
  loading state; `delay: false` shows it at once. Material's indicators
  leave the wait to the app. A bar of known progress shows at once.

## Choosing, finished

- **`KTable.onCheckAll`**: a box in the header ticks every row, shows a
  dash when some are ticked, and ticks them all then, as Material's
  DataTable does. **`empty`** shows under the header with no rows, and
  **`loading`** runs dots there instead.
- **`KSelectionBar`**: F6 moves the keyboard into it and back (the key
  that moves between a window's parts; Ctrl+B, Bitwarden's, is bold in an
  editor), and a screen reader hears "Selection cleared" as it goes.
- The tick has a third state, a dash, for some ticked.

## A long trail keeps its ends

- **`KTrail` collapses its middle** where it does not fit: the first step
  and those nearest the screen stay, and the places between go behind an
  ellipsis that opens them as a menu; narrower still, the first goes too.
  It no longer scrolls sideways. Flutter has no breadcrumb to follow;
  this is Bitwarden's and Fluent's way.

## Rows that fold, never clip

- **`KCommandBar` and `KSelectionBar` fold** the commands that do not fit
  into a "more" menu, from the last, keeping their icon, label, shortcut
  and reason: list the most important first. Flutter's `OverflowBar`
  stacks what does not fit; a bar of commands folds it away.
- **`KSegmented` is a `KSelect`** where its segments do not all fit,
  rather than cutting their labels short; it takes a `label` to be heard
  by.

## A screen named as it opens

- **`KPageTitle` names its screen** (`namesRoute`), as Material's AppBar
  does on every platform but Apple's, so a screen reader says the title
  as the screen opens: going into a folder is heard.

## Disabled, and why

- **`disabledReason`** on `KButton`, `KIconButton`, `KCommandButton` and
  `KMenuItem`: while disabled, it is the tooltip and what a screen reader
  hears after the name, and the control stays a Tab stop that does nothing
  (`KPressable.focusableWhenDisabled`, after WAI-ARIA's aria-disabled),
  so a keyboard reaches it. Material has `DropdownButton.disabledHint`
  and no more. `KPressable` and `KSurface` take `semanticsHint`.

## Names cut in the middle

- **`KMiddleText`**: a name on one line, cut in the middle where it does
  not fit, keeping its start and its extension (`Letter to the c…ncil.odt`),
  heard whole. Flutter's ellipsis cuts only the end. `KFileTile`'s names
  use it.

## Shortcuts in the app's language

- **`shortcut:` is a `SingleActivator`**, not a string, on `KIconButton`,
  `KCommandButton`, `KTool`, `KMenuItem` and `KTooltip`: the design system
  writes it in the app's language (`Ctrl+Shift+N`, `Strg+Umschalt+N`) and
  with the Mac's symbols there (`⌃ ⇧ N`), after Material's menu labels.
  `KLocalizations.shortcut` does it; the key names are words, in both
  languages. Shown only: the app binds the keys. *Replace `'Ctrl N'`
  with `SingleActivator(LogicalKeyboardKey.keyN, control: true)`.*

## Busy buttons

- **A press can take a while**: `KButton`, `KIconButton` and
  `KCommandButton` take a `KPressCallback`, which may return a future.
  While it runs a second press does nothing; past `KMotion.busyDelay`
  (75ms) running dots stand in for the content and a screen reader hears
  "Working". While a dialog it opened is over it, it shows nothing, so a
  press awaiting a confirmation is not busy behind it. What it throws is
  reported. `KAsyncPress` is the behaviour
  alone; `KPressable` and `KSurface` take `semanticsValue`.

## The Widgetbook

- **`widgetbook/` in place of `example/`**: every component in every state
  on Widgetbook, each drawn in a `KApp` under a bar of light or dark,
  contrast, density, accent, language, direction and text size, with knobs
  on the files components. `test/widgetbook_test.dart` opens every use
  case. klaku.org/design is its web build.
- **Fixed**: a trail's steps were cut off at large text sizes; they grow
  with it now.

## Files and places

- **New**: `KPageTitle(trail:)` with `KCrumb` and `KTrail`; `KSidebar`
  with `KSidebarSection` and `KSidebarItem`; `KFileTile` (`.picture`,
  `.text`, `.folder`, `.document`) and `KFileIcon`; `KTable` with
  `KColumn`; `KSelection` and `KSelectionBar`; `KDraggable` and
  `KDropTarget`; `showKSheet`; `KFootBar`; `KTileBoard.onHoldHole`.
- **`KTile` and `KListRow` take `checked`**: a box to tick while things
  are chosen; `KSurface` takes `semanticsChecked`.
- **Fixed**: in a `KRovingGroup` with a chosen item, Tab after the arrows
  had moved on went back to the chosen one instead of leaving; the Tab
  stop now follows the focus while it is in the group.
- **Words**: `path`, `contentsOf`, `addHere`, `selectedCount`,
  `clearSelection`, `sortBy`, `ascending`, `descending`, `widthOf`.

## The rebuild (plan.md)

- **Colour is worked out, not written down.** Grounds by lightness in
  OKLCH; everything on them solved for the contrast it must reach. Light
  and dark, normal and high contrast, any accent. `KScheme`, `KColors` (one
  colour a role), `KTone` to set a subtree on another ground. The dark
  grounds are warm, as the inks were.
- **The theme is a value**: built again unchanged, it rebuilds nothing.
- **Tokens out of Flutter**: `dart run tool/tokens.dart` writes Design
  Tokens and klaku.org's CSS.
- **Type** is a table: `item` and `mono` (Geist Mono) added, prose by
  `typography.prose(size)`, the text scale damped for large type.
- **The layout grid is the room's** (`KLayoutScope`); `KDensityScope`.
- **`KApp`** is the design system's root, with no I/O; an app's root is
  `KlakuApp` in `klaku_app`, which adds the agent and the system's accent
  and contrast. *Replace `KlakuApp` from klaku_ui with `KApp` in tests,
  and import `klaku_app` in an app.*
- **Every control takes `semanticIdentifier`**, held by a test; a choice
  is one Tab stop (`KRovingGroup`); `takesFocus: false`.
- **Swatches by name**: `KTile`, `KAppTile`, `KAppIcon` and `KListRow` take
  a `KSwatchName`; `KTile`'s `color` and `ink`, and `KIconButton`'s and
  `KCaptionButton`'s `color`, are gone, for tones.
- **New**: `KToast` (with undo), `KMessage`, `KProgress`, `KEmpty`,
  `KBadge`, `KIntent`; `KRadioGroup`, `KSlider`, `KSelect`, `KSearchField`,
  `KLink`; `KToolbar`, `KPopover`, `KSplitView`; `KSetting`, `KStep`,
  `KConfirmInline`, `KField`.
- **Words**: `KLocalizations`, English and German; `agoOf` and
  `KTimeAgo` in the app's language.
- **Fixed**: menus close on a press outside; a row's colour strip and a
  switch mirror right to left; component sizes live with their components
  (`KMenuSizes`, `KCommandSizes`).
- **Rules**: an app writing a colour, a font size or a duration fails
  `test/apps_rules_test.dart`.

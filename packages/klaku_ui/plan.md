# klaku_ui: the rebuild

The design system as it should be: a foundation for every Klaku app and,
later, a desktop. Everything in it may be rebuilt; what is kept is kept
because it was chosen again, not because it was there.

## The bar

"Better than Material" is measured, not claimed. The system is done when:

- **Every scheme passes.** Light and dark, each at normal and high contrast,
  and under any accent a person picks: text roles 4.5:1 (7:1 at high
  contrast) on every surface they can sit on, control edges 3:1, checked by
  test over every pair, not a sample.
- **Nothing is only for a mouse, a finger or an eye.** Every component works
  by keyboard alone, by touch alone and by screen reader alone (Orca on
  Linux, TalkBack on Android), at 200% text, right to left, and with reduced
  motion; each by test, and by hand once per component.
- **Every app is open to agents.** Every control can be named (`id`) and
  acted on through the semantics tree; a test fails a component that cannot.
- **Apps choose meaning, never looks.** No colour, size, font or duration is
  written in an app: a lint fails it. A component takes what it is for
  (emphasis, intent, size, tone), and the system decides how that looks.
- **One source.** Colours, type and space are defined once and reach the
  apps, klaku.org and a design tool from it; a test fails drift.
- **It is documented.** Every component has its anatomy, variants, states,
  keyboard, screen-reader and content rules, and what not to do with it, in
  the catalog, which is published on klaku.org.
- **It stays small.** A component is a page of code over shared layers, not
  a page of parameters. Material's `ThemeData` has a hundred fields and its
  buttons twenty state properties each; ours do not.

## What stays

Chosen again, after looking at Material, Cupertino, SwiftUI, Compose, Forui,
Mix/Remix, shad, fluent_ui, yaru, libadwaita, React Aria and Radix:

- **The look** (direction "H": Metro, type-led, quiet): type as the chrome,
  square, flat and ruled, warm neutrals and one accent, the grid, the
  swatches, tiles. It is refined here, not replaced; a change of direction
  is shown before it is made.
- **No Material, no Cupertino.** Flutter itself has now split them out
  (`material_ui`, `cupertino_ui`) to leave a style-neutral core; we build on
  that core.
- **Flutter's raw widgets** under ours: `RawMenuAnchor`, `RawTooltip`,
  `RawRadio`, `OverlayPortal`, `EditableText`, `WidgetStatesController`,
  `WidgetStateProperty`.
- **Tests as the guard:** contrast, the import rule, goldens, behaviour.
- **The agent contract** (`klaku_agent`), which no other system has.

## Architecture

Layers, each importing only those below it.

```
tokens      colour science, ramps, scales: plain values, no widgets
theme       schemes, scopes (tone, size), the theme handed down
behaviour   pressing, focus, keyboard models, overlays, semantics: no look
styles      how each component looks, derived from the theme: private
components  what apps use, by meaning
patterns    compositions every app needs: settings, onboarding, search…
```

And beside them:

- `klaku_app`: the app root (`KlakuApp`), which joins the design system to
  the agent, the system's settings and the words. `klaku_ui` no longer
  depends on `klaku_agent`.
- `klaku_lints`: an analyzer plugin holding the rules apps must keep.
- The Widgetbook (`widgetbook/`), which is also the documentation.

### Colour

- **Worked out, not written down** (`lib/src/tokens`), after Adobe's
  Leonardo: grounds are set by lightness in OKLCH (the page, sunken,
  raised, canvas; a swatch's paper), and everything drawn on a ground is
  solved for the contrast it must reach against it: a rule 1.22:1, faint
  ink 2:1, a control's edge 3:1, muted text, links and the focus ring 4.5:1
  on every ground of the tone. Ink is set by lightness (near-black,
  off-white) with a 7:1 floor. A fill and what is written on it are found
  together: white where white reads, near-black where it does not.
- **Hues** (`KHues`) say only how strongly each job is coloured: the warm
  neutral, Klaku blue, danger, and each swatch, light and dark. Yellow's
  paper is lifted, since yellow turns olive below the top.
- **High contrast** is higher targets (7:1 text, 4.5:1 edges, 1.6:1
  rules), not a second palette.
- **Accent from the system.** Klaku blue, or the accent the person chose
  (the XDG portal's `accent-color` on Linux, the system palette on Android):
  a hue is made from it (`KHue.fromSeed`) and held to the same contrast,
  by a sweep of hues in `test/colour_test.dart`. Contrast from the
  system too (`org.freedesktop.appearance contrast`, `highContrast` on
  Android).
- **Tones.** A subtree can be set on another ground: `KTone.sunken`,
  `.raised`, `.inverse` or `.swatch(butter)`. Inside, every role is solved
  again against that ground, in its hue. Nothing inside asks what it sits
  on; an icon button on a yellow note is an icon button.
- **Emphasis** is roles, not alphas: `ink`, `inkMuted`, `inkFaint`, and the
  prose roles. No colour is a percentage of another unless it is a state
  wash.
- **Data colours:** an ordered set for charts, separable in both schemes and
  to the common colour blindnesses.

### Type

- Hanken Grotesk, 300–700, and Geist Mono for code: chosen in phase 2
  against JetBrains Mono (ligatures on by default, wrong for what a person
  types), IBM Plex Mono (serifs, IBM's voice) and Red Hat Mono (no arrows),
  as the plain grotesque nearest Hanken's texture.
- A scale for chrome (`hero` … `micro`) and one for prose (headings, body,
  quote, code, link), every line on the 4px baseline, set in one table.
- Figures: tabular where things line up (times, counts, sums), proportional
  in prose.
- Text scale: honoured to 200%; large styles grow less than small ones, so
  a heading does not swallow a screen.

### Space, size and layout

- Space on 4px, named by size. Strokes: hairline, control, focus.
- **Density** (`compact`, `comfortable`) is a scope (`KDensityScope`), as
  SwiftUI's `controlSize` is: a phone page can hold a compact toolbar. The
  platform sets the default. Component sizes live with their component
  (`KMenuSizes`, `KCommandSizes`), not on the density.
- **The layout grid follows the container**, not the window
  (`KLayoutScope`, by `LayoutBuilder`): a note window on the web desk, a pane
  in a split view and a tiled window each get the grid for their own width.
  Columns, gutter and margin as now.
- Hit targets: 48px under a finger, whatever is drawn.

### Shape, elevation and layers

- Corners square (named per use, in case one ever differs).
- Shadows for what floats, nothing else, at two heights.
- One order of layers for everything over the page: popovers and menus,
  then dialogs, then toasts, then tooltips; one overlay host decides
  (phase 4). An overlay draws on its own tone, raised or inverse, whatever
  it was opened from.

### Motion

- Three durations and two curves, as now; springs for what a finger
  throws when a component first throws something.
- Gesture timings in one place (`KMotion.hold`, `.repeat`, `.hoverDelay`).
- Reduced motion: things still change place, at once or by a fade.

### Theme and scopes

- `KlakuTheme` hands down one immutable theme with value equality and `lerp`,
  so it animates and never rebuilds the tree for nothing.
- Scopes change part of it for a subtree: `KTone`, `KControlSize`,
  `KTone.inverse` (a dark panel in a light app).
- Overlays draw by the theme of what opened them.

### Behaviour

- A headless layer: pressing, toggling, roving focus and type-ahead, focus
  that shows for the keyboard and not after a click, focus traps, overlays
  and their placement, dragging, text input, the semantics of each.
- Built on **naked_ui** if a spike proves it (phase 4): the same model as
  ours, no Material, far wider and well tested. Behind our own widgets, so
  no app imports it and replacing it touches only this layer. What it lacks
  we keep: focus shown by the keyboard alone, `id`, hit sizes, the keys'
  one-surface touch, the tile board.
- **One contract for every interactive thing:** a null callback disables
  it; `id` names it for tests and agents; `focusNode` and `autofocus`; a
  label where nothing drawn says what it is; never takes the focus from a
  field when it should not (`takesFocus: false`).

### Styles

- Each component's look is an immutable style (fills, inks and edges as
  `WidgetStateProperty`, sizes, type) derived in one place from the theme.
- **Private.** Apps do not restyle a component; they choose its meaning.
  The styles exist to keep look apart from behaviour, to test the look, and
  to let a desktop supply another preset.

### Components

The shared vocabulary of meaning:

- **Emphasis:** `high` (the one thing to do), `medium`, `low`.
- **Intent:** `neutral`, `accent`, `danger`.
- **Size:** from the scope, rarely given.

The v1 set, by family:

- **Actions:** button, icon button, link, toolbar, command bar, caption
  buttons.
- **Inputs:** text field, text area, search field, number field, checkbox,
  radio group, switch, slider, segmented control, select, combobox, swatch
  picker, date and time.
- **Navigation and selection:** pivot (tabs), menu, context menu, menubar,
  list and list row, tree, breadcrumb.
- **Containers:** page, page header, section, dialog, popover, sheet (on a
  phone), split view with resizable panes, tile, tile board, window frame
  (with `klaku_window`).
- **Feedback:** tooltip, toast (with undo), inline message, progress
  (determinate, indeterminate), busy, empty state, badge and count.
- **Display:** time (`timeAgo`, dates), numbers and sizes, tag, avatar or
  app icon, keys (`KKeys`), divider, section label.

Each has a page in the catalog and a spec beside its code: anatomy,
variants, states, keyboard, screen reader, content, sizes, don'ts.

### Patterns

Compositions with their own widgets where they recur:

- A screen's header (title, count, actions, close last), and when to use a
  command bar instead.
- Settings: rows with their control under or beside the title, sections.
- Onboarding and setup: numbered steps, each done or to do.
- Search: a field that filters in place, results, no results.
- Master and detail: a list with an item open, side by side or over it.
- Forms: labels, help, errors as you leave a field, a summary on submit.
- Destroying: undo by toast where it can be undone, confirm where it
  cannot, confirm in place where a dialog is too much.
- Empty, loading and failed: what each screen shows for each.
- Windows: frameless frames, a window's header, multitasking on the desk.

### Words

- Every string the system shows comes from `KLocalizations`: English first,
  and German to prove the rest (long words, capitalised nouns, which breaks
  "chrome is lower case" done with `toLowerCase`: lower case is a choice per
  string per language, not a transform).
- Formats: times, dates, durations, numbers, sizes, plurals.
- A voice guide: plain words, lower-case chrome, sentence-case content,
  errors that say what to do.
- Right to left, checked by goldens.

### Tests and tooling

- Goldens per component over the matrix that matters: scheme (4) × size
  (2), and right to left once.
- Behaviour tests per component: pointer, touch, keyboard, semantics.
- Contrast over every role on every ground in every scheme, and over
  generated accents (a sweep of hues).
- Contracts: every public interactive widget takes `id`; theme equality
  and `lerp` cover every field; nothing imports Material.
- `klaku_lints`: no `Color(`, `TextStyle(fontSize`, literal `Duration` or
  `EdgeInsets` of a literal in an app; no `GestureDetector` where a
  pressable belongs.
- Token export: `tool/tokens.dart` writes `tokens/klaku.tokens.json`
  (DTCG 2025.10) and `site/src/css/tokens.css`; a test fails when they are
  out of date.

## Phases

Each phase leaves every app building and passing, with the goldens looked
at. Apps move with the system, in the same change.

0. **Baseline.** Goldens of every app's screens, to compare before and
   after; this plan.
1. **Colour.** OKLCH and ramps; roles as steps; four schemes; tones; the
   contrast sweep; theme equality; the token export, and the site on it.
2. **Foundations.** Type (prose, mono, figures, text scale); emphasis;
   control size as a scope; `KLayoutScope`; layers; motion and gesture
   timings; icon sizes.
3. **Theme and app.** The theme and its scopes; `klaku_app` with
   `KlakuApp`; the system's accent, contrast and scheme on Linux and
   Android. (`KLocalizations` went to phase 7, with the rest of the words.)
4. **Behaviour.** The naked_ui spike (button, checkbox, tooltip, menu:
   goldens unchanged, behaviour and agent tests passing) and the decision;
   then the layer, and the `id` contract test.
5. **Components.** Rebuilt by family on behaviour and styles, the missing
   ones added, each with its spec and catalog page.
6. **Patterns.** As above, and the apps' own versions replaced.
7. **Words.** Strings, formats, German, right to left, the voice guide.
8. **Docs and rules.** The catalog as the documentation, on klaku.org;
   `klaku_lints` on in every app; a changelog; how a component is added.

Later: a design-tool library from the tokens (Penpot reads DTCG), and the
pieces of a Klaku desktop.

## Decisions taken

- The accent follows the system's, falling back to Klaku blue.
- The tokens drive klaku.org; the site's hand-kept colours go.
- Source of truth is Dart (typed, tested, computed); JSON and CSS are
  exported from it, not the other way.
- Component styles are private; no per-app theming of components.
- naked_ui failed its spike (phase 4): a control of its owns its semantics
  node and takes no identifier, and one set around it lands on the parent
  node, one set inside on a node of its own without the tap; an agent
  naming `key.7` would press nothing. The behaviour layer is ours, with
  naked_ui read as prior art (its keyboard models, its tests).

## Progress

- [x] 0 Baseline: `test/screens/` in every app, by `testScreens` (`package:klaku_ui/testing.dart`)
- [x] 1 Colour: `lib/src/tokens` (OKLCH, roles by contrast target, tones), `KScheme`, `KTone`, `test/colour_test.dart`, `tool/tokens.dart` and the site on its CSS. Components still take `swatch:`/`color:`; they move onto tones in phase 5.
- [x] 2 Foundations: the type scale as tokens (`item`, `mono`, prose, `KTextScaler`), Geist Mono, `KLayoutScope`, `KDensityScope`, gesture timings, overlays on their own tones, Notes' markdown on roles and prose, type in the export.
- [x] 3 Theme and app: `KApp` in the design system, no I/O; `klaku_app`'s `KlakuApp` with the agent, the XDG portal's accent and contrast (tested over a real bus in process) and Android's palette (plugin).
- [x] 4 Behaviour: naked_ui spiked and declined (no identifiers); `KRovingGroup` (one Tab stop, arrows choose, mirrored right to left) under segments and swatches; `takesFocus: false`; the `semanticIdentifier` contract on every interactive component, held by `test/contract_test.dart`. The overlay host and its order come with toasts, in phase 5.
- [x] 5 Components: tones in place of colours; feedback (toast with undo, the layer over the navigator, message, progress, empty, badge); inputs (radio group, slider, select, search field, link); containers (toolbar, popover, split view); component sizes with their components; menus close outside. Not yet built, as no app needs them: a date picker, a tree, a menubar, a number field, data colours. The sheet, the breadcrumb (`KPageTitle(trail:)`), a sidebar, file tiles, a table, choosing, dragging and a foot bar came with the file manager's screens. Styles stay inside each component, reading roles: a separate style layer waits for a second preset (the desktop) to need it.
- [x] 6 Patterns: `KSetting`, `KStep`, `KConfirmInline`, `KField` in `lib/src/patterns`, and Notes' and the keyboard's own versions replaced. Master and detail is `KSplitView` wide; a pattern of its own when a second app needs it.
- [x] 7 Words: `KLocalizations` (English, German) for every word the design system has, given by `KApp` with Flutter's; `agoOf` counted and worded per language; a right to left specimen, which found the row's colour strip and the switch unmirrored. A voice guide is the README's; formats beyond times wait for an app to need them.
- [x] 8 Docs and rules: the catalog on klaku.org/design (`npm run demo:design`); `test/apps_rules_test.dart` in place of an analyzer plugin, run by the pre-commit hook like every test, a line excused only with `// klaku:` and its reason; this CHANGELOG; the README's steps for a component. A design-tool library from the tokens is still to come.

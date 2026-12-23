# Prior art

Other app platforms that are close to what this package aims for, kept to
compare against when deciding how a part should work. Nothing here is a
decision; a decision is written into the code, the README or `plan.md` in
its own terms.

## GNOME's application platform

GLib's `GApplication`, `GAction` and `GSettings`, with libadwaita and
gettext.

- **Actions.** An app declares named actions, each with an optional
  parameter type and an optional state, grouped as `app.` (the whole app)
  or `win.` (one window). Menus, shortcuts and other processes over
  D-Bus all activate the same actions, and a stateful boolean action is a
  toggle a menu shows checked.
- **Settings.** A schema lists every key with its type, default, summary
  and description, and every process sees a change at once.
  `g_settings_create_action` makes any key a stateful action, so a
  setting needs no command of its own.
- **Identity.** One reverse-DNS id names the app's D-Bus name, desktop
  file, settings schema and icon.

## KDE Frameworks and Kirigami

One codebase for the Plasma desktop, Plasma Mobile and Android.

- **KConfigXT.** Typed settings classes generated from an XML
  description of each key, and dialogs that bind widgets to keys by name.
- **KActionCollection and KXMLGUI.** Menus, toolbars and user-editable
  shortcuts come from one list of actions. `KCommandBar` searches that
  list in every KXMLGui app, as a command palette.
- **KI18n.** Every string is translated, with plurals and context.

## Apple's App Intents

- **Intents and entities.** An app declares typed actions (intents) and
  the things they act on (entities, each with an id, a query to find it
  and a display representation). Shortcuts, Siri, Spotlight, widgets and
  Apple Intelligence all call the same intents.
- **On-screen awareness.** A list row tagged with its entity's id lets
  the assistant resolve "this one" from what is on screen.
- **Schemas.** An app can conform its intents and entities to
  system-defined domains (calendar, files, mail), so the assistant
  understands them with no phrases or descriptions of the app's own.
- **Confirmation.** Destructive intents are confirmed by the system
  before they run.

## Android's AppFunctions

Android 16's way for apps to expose functions to on-device agents.

- A Kotlin function annotated `@AppFunction` becomes callable by agents
  holding `EXECUTE_APP_FUNCTIONS`. Its schema is generated from its
  signature at build time, and its KDoc can be its description.
- The generated schema is indexed by the system at install, so agents
  find an app's functions before it runs.

## The Model Context Protocol

The protocol `klaku mcp` speaks.

- Each tool has an input schema, an optional output schema and hints
  (`readOnlyHint`, `destructiveHint`, `idempotentHint`,
  `openWorldHint`), so a client can let reads through and confirm what
  destroys.
- A server can change its tools and say so with
  `notifications/tools/list_changed`.
- The spec asks for a person able to deny each call, and for visible
  signs when tools run.

## VS Code's extension manifest

- An extension declares its commands, menus and keybindings in its
  manifest. The palette shows them before the extension's code has
  loaded, and calling one starts the extension.
- A command's `enablement` applies to every menu and keybinding at once.

## Fuchsia's components

- Each component's manifest declares the capabilities it uses, offers and
  exposes, and gets only what its parent routes to it. Nothing is
  ambient: no file system or network it did not ask for.
- The kernel enforces the routing, which ordinary Linux and Android
  processes cannot.

## Monorepo tooling

- **Nx.** Generators that make apps and libraries, and lint rules that
  fail an import across a boundary a project's tags forbid.
- **ArchUnit.** Architecture rules for Java written as unit tests.
- **Very Good Ventures' `very_good_cli`.** Flutter app templates with
  tests and strict lints from the first commit.
- **Canonical's Ubuntu Flutter apps** (`yaru` and the `ubuntu_*`
  packages). A suite of Linux desktop apps on shared packages, with a
  service locator.

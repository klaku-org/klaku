# klaku_ui

The **design system** every app draws with, on
Flutter's widgets layer; nothing imports Material or Cupertino, and tests
hold that. Its README is the guide; `widgetbook/` is its Widgetbook, every
component in every state (klaku.org/design), and under Apps a folder per
app of its screens (`widgetbook/lib/apps/`); the README's "Decisions" say why it is as it
is. Colour and type are worked out in
`lib/src/tokens` (plain Dart) and written out for klaku.org, the web
desktop's page and design tools by `dart run tool/tokens.dart`. After a change in look, the goldens
are written again here (`test/goldens/`) and in the apps (`test/screens/`,
each app's screens light and dark) and looked at: the `golden-review`
skill.

A control's story, or a comparison of designs for it, shows every state:
at rest, hovered, focused, filled, in error and disabled, light and dark.
An option that looks right at rest can fail in error or disabled.

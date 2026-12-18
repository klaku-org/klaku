# klaku_ui

The **design system** every app draws with, on
Flutter's widgets layer; nothing imports Material or Cupertino, and tests
hold that. Its README is the guide; `widgetbook/` is its Widgetbook, every
component in every state (klaku.org/design), and under Apps a folder per
app of its screens (`widgetbook/lib/apps/`); `plan.md` is
the rebuild under way, phase by phase. Colour and type are worked out in
`lib/src/tokens` (plain Dart) and written out for klaku.org and design
tools by `dart run tool/tokens.dart`. After a change in look, the goldens
are written again here (`test/goldens/`) and in the apps (`test/screens/`,
each app's screens light and dark) and looked at: the `golden-review`
skill.

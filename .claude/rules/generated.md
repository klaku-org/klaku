# Generated files

Never edit or reformat a generated file by hand (`*.g.dart`, bindings,
tables, the words `flutter gen-l10n` writes into `l10n/generated`, a
`CHANGELOG.md`). Change its source or its generator, and
generate it again. Exclude generated files when running `dart format`
over a folder.

Data derived from an external source (Flutter's key tables, Unicode's
emoji, an icon font) is generated from that source, preferably at build
time from the copy the flake pins, so it stays in sync. If it has to be
checked in, check in the generator too, with a note on how to run it.
Never check in a frozen copy that nothing can regenerate.

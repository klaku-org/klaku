# Klaku Calculator

**Klaku Calculator**, a sum typed or tapped, its answer
shown as it is written, worked out exactly (fractions of `BigInt`s, so
0.1 + 0.2 is 0.3), and kept on a tape. `lib/src/domain` has the numbers
(`Exact`, `formatNumber`) and the sums (`evaluate`, `tidy`);
`lib/src/ui/calculator` the page and its view model. Its words are
`lib/l10n`'s ARB files, English and German, generated into
`lib/src/l10n/generated` by `flutter gen-l10n` (`l10n.yaml`) and read
through `stringsOf`; why a sum has no answer is a reason
(`InvalidReason`), worded by the view. No platform code of
its own (`test/layering_test.dart` holds that): its window is
`klaku_window`'s `AppWindow`, frameless on Linux.
Run with `klaku dev run calculator`; open work in `apps/calculator/todo.md`.

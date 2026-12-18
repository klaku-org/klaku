# Klaku Calculator

**Klaku Calculator**, a sum typed or tapped, its answer
shown as it is written, worked out exactly (fractions of `BigInt`s, so
0.1 + 0.2 is 0.3), and kept on a tape. `lib/src/domain` has the numbers
(`Exact`, `formatNumber`) and the sums (`evaluate`, `tidy`);
`lib/src/ui/calculator` the page and its view model. No platform code of
its own (`test/layering_test.dart` holds that): its window is
`klaku_window`'s `AppWindow`, frameless on Linux.
Run with `klaku-calculator-run`; open work in `apps/calculator/todo.md`.

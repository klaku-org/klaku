import 'package:flutter/widgets.dart';

import '../../domain/exact.dart';
import '../../domain/sum.dart';

/// A completed sum on the tape: the sum as written (tidied) and its result.
@immutable
class TapeEntry {
  const TapeEntry(this.sum, this.value);

  final String sum;
  final Exact value;
}

/// Everything the calculator screen shows, as plain values: the sum being
/// typed, the tape, and the result. `CalculatorViewModel.state` builds the
/// current one; Widgetbook stories build their own.
@immutable
class CalculatorState {
  const CalculatorState({this.sum = '', this.tape = const [], this.answer, this.settled = false, this.error});

  /// The sum as typed so far.
  final String sum;

  /// Completed sums, oldest first.
  final List<TapeEntry> tape;

  /// The result to show: the current sum's, or the last completed sum's while
  /// nothing new has been typed.
  final Exact? answer;

  /// Whether [answer] is from a completed sum rather than the one still being
  /// typed.
  final bool settled;

  /// Why the last sum submitted has no result. Cleared when the sum changes.
  final Invalid? error;
}

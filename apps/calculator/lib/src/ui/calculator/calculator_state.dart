import 'package:flutter/widgets.dart';

import '../../domain/exact.dart';
import '../../domain/sum.dart';

/// A sum worked out, kept on the tape: as it was written, tidied, and what
/// it came to.
@immutable
class TapeEntry {
  const TapeEntry(this.sum, this.value);

  final String sum;
  final Exact value;
}

/// What the calculator shows, as values: the sum being written, the tape,
/// and the answer. `CalculatorViewModel.state` is it now; a story makes one.
@immutable
class CalculatorState {
  const CalculatorState({this.sum = '', this.tape = const [], this.answer, this.settled = false, this.error});

  /// The sum as it is written.
  final String sum;

  /// The sums done, oldest first.
  final List<TapeEntry> tape;

  /// The answer to show: the sum's as it is written, or the last one done
  /// while nothing new is.
  final Exact? answer;

  /// Whether [answer] is a sum done, not one still being written.
  final bool settled;

  /// Why the sum just asked for has no answer, until it is changed.
  final Invalid? error;
}

import 'package:flutter/foundation.dart';

/// How the last ping of a paired device went.
@immutable
sealed class PingResult {
  const PingResult();

  /// In English, for agents; a person reads it in their language.
  String get description;
}

/// It answered after [roundTrip], directly or through a relay.
class Pinged extends PingResult {
  const Pinged(this.roundTrip, {required this.direct});

  final Duration roundTrip;
  final bool direct;

  /// The round trip in milliseconds, to a tenth.
  String get milliseconds => (roundTrip.inMicroseconds / 1000).toStringAsFixed(1);

  @override
  String get description => '$milliseconds ms, ${direct ? 'direct' : 'through a relay'}';

  @override
  bool operator ==(Object other) => other is Pinged && other.roundTrip == roundTrip && other.direct == direct;

  @override
  int get hashCode => Object.hash(roundTrip, direct);
}

/// It did not answer.
class NoAnswer extends PingResult {
  const NoAnswer();

  @override
  String get description => 'No answer';
}

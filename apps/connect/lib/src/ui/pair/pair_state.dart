import 'package:flutter/foundation.dart';

/// The pairing screen, as plain values.
@immutable
class PairState {
  const PairState({this.ticket, this.pairing = false, this.error});

  /// This device's invitation, once made.
  final String? ticket;

  /// Whether a pairing with another device's invitation is under way.
  final bool pairing;

  /// Why the last pairing failed.
  final String? error;
}

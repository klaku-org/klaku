import 'package:flutter/widgets.dart';

import 'tooltip.dart';

/// Wraps [child] with [reason] as its tooltip, when given, so a disabled
/// control explains why on hover, on long-press and to screen readers.
Widget whyDisabled(String? reason, Widget child) => reason == null ? child : KTooltip(message: reason, child: child);

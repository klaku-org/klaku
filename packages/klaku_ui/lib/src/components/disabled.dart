import 'package:flutter/widgets.dart';

import 'tooltip.dart';

/// [child] with why it is disabled as its tooltip, while [reason] is given:
/// what a disabled control that says why shows on hover and a long press,
/// and a screen reader hears.
Widget whyDisabled(String? reason, Widget child) => reason == null ? child : KTooltip(message: reason, child: child);

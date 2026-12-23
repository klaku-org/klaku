import 'package:flutter/widgets.dart';

import '../l10n/generated/calculator_strings.dart';

export '../l10n/generated/calculator_strings.dart' show CalculatorStrings;

/// The calculator's words in [context]'s language, English where the app gave
/// none, as a story in the Widgetbook does.
CalculatorStrings stringsOf(BuildContext context) =>
    CalculatorStrings.of(context) ?? lookupCalculatorStrings(const Locale('en'));

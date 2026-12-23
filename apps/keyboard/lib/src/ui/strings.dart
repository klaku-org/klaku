import 'package:flutter/widgets.dart';

import '../l10n/generated/keyboard_strings.dart';

export '../l10n/generated/keyboard_strings.dart' show KeyboardStrings;

/// The app's words in [context]'s language, English where the app gave none,
/// as a story in the Widgetbook does.
KeyboardStrings stringsOf(BuildContext context) =>
    KeyboardStrings.of(context) ?? lookupKeyboardStrings(const Locale('en'));

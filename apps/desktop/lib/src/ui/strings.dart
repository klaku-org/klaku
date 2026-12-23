import 'package:flutter/widgets.dart';

import '../l10n/generated/desktop_strings.dart';

export '../l10n/generated/desktop_strings.dart' show DesktopStrings;

/// The app's words in [context]'s language, English where the app gave none,
/// as a story in the Widgetbook does.
DesktopStrings stringsOf(BuildContext context) =>
    DesktopStrings.of(context) ?? lookupDesktopStrings(const Locale('en'));

import 'package:flutter/widgets.dart';

import '../l10n/generated/files_strings.dart';

export '../l10n/generated/files_strings.dart' show FilesStrings;

/// The app's words in [context]'s language, English where the app gave none,
/// as a story in the Widgetbook does.
FilesStrings stringsOf(BuildContext context) => FilesStrings.of(context) ?? lookupFilesStrings(const Locale('en'));

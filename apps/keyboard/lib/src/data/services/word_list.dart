import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/words.dart';

/// Loads the English word list the keyboard suggests from, from the app's
/// assets (see `tool/words.dart`). Parsed off the main isolate where possible,
/// since it has about sixty thousand words.
Future<Words> loadWords([AssetBundle? bundle]) async {
  final list = await (bundle ?? rootBundle).loadString('assets/words/en.txt');
  return compute(Words.parse, list);
}

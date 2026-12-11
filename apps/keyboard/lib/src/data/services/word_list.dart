import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/words.dart';

/// The English words the keyboard suggests from, in the app's assets; see
/// `tool/words.dart`. Read off the main isolate where there is one: there
/// are sixty thousand.
Future<Words> loadWords([AssetBundle? bundle]) async {
  final list = await (bundle ?? rootBundle).loadString('assets/words/en.txt');
  return compute(Words.parse, list);
}

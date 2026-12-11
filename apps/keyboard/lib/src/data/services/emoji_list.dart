import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/emoji.dart';

/// Unicode's emoji, in the app's assets; see `tool/emoji.dart`.
Future<List<EmojiGroup>> loadEmoji([AssetBundle? bundle]) async {
  final list = await (bundle ?? rootBundle).loadString('assets/emoji/emoji.txt');
  return compute(parseEmoji, list);
}

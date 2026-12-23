import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// An emoji per Unicode: the text it types, the Unicode emoji version it was
/// added in, and, for people and hands, its variants in each of the five skin
/// tones.
///
/// {@category Content}
class KEmoji {
  const KEmoji(this.text, this.name, {this.version = 0, this.tones = const []});

  final String text;

  /// Its CLDR name, e.g. "waving hand", which screen readers announce.
  final String name;

  final double version;
  final List<KEmoji> tones;

  /// The newest emoji version a system with Noto Color Emoji is guaranteed to
  /// draw, used where the system can't be asked: the desktop, and Flutter's web
  /// build, which falls back to that font.
  static const drawnEverywhere = 15.1;

  /// Unicode's emoji groups, loaded once from klaku_ui's assets.
  static Future<List<KEmojiGroup>> load([AssetBundle? bundle]) {
    if (bundle != null) return _read(bundle);
    return _loaded ??= _read(rootBundle);
  }

  static Future<List<KEmojiGroup>>? _loaded;

  /// The groups text fields offer: limited to what [drawnEverywhere] covers.
  static Future<List<KEmojiGroup>> drawable() =>
      _drawable ??= load().then((groups) => drawableNow = [for (final group in groups) group.upTo(drawnEverywhere)]);
  static Future<List<KEmojiGroup>>? _drawable;

  /// [drawable], once loaded, so it can be shown immediately without waiting a
  /// frame.
  static List<KEmojiGroup>? drawableNow;

  // Decoded and read here, not on an isolate as loadString would one this
  // long: it is quick, and a test can wait for it. An app has it under
  // klaku_ui's name; klaku_ui's own tests, as their own.
  static Future<List<KEmojiGroup>> _read(AssetBundle bundle) async {
    ByteData data;
    try {
      data = await bundle.load('packages/klaku_ui/$_asset');
    } on FlutterError {
      data = await bundle.load(_asset);
    }
    return KEmojiGroup.parse(utf8.decode(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes)));
  }

  static const _asset = 'assets/emoji/emoji.txt';

  @override
  String toString() => text;
}

/// A Unicode emoji group, in Unicode's order, e.g. "Smileys & Emotion",
/// "Flags".
///
/// {@category Content}
class KEmojiGroup {
  const KEmojiGroup(this.name, this.emoji);

  final String name;
  final List<KEmoji> emoji;

  /// This group limited to emoji and tones a system that draws up to [version]
  /// can show.
  KEmojiGroup upTo(double version) => KEmojiGroup(name, [
    for (final e in emoji)
      if (e.version <= version)
        KEmoji(
          e.text,
          e.name,
          version: e.version,
          tones: e.tones.every((t) => t.version <= version) ? e.tones : const [],
        ),
  ]);

  /// Parses the groups from a list in the format `tool/emoji.dart` writes.
  static List<KEmojiGroup> parse(String list) {
    final groups = <KEmojiGroup>[];
    for (final line in list.split('\n')) {
      final fields = line.split('\t');
      if (fields case ['#', final name]) {
        groups.add(KEmojiGroup(name, []));
      } else if (fields case [final text, final version, final name, ...final rest] when groups.isNotEmpty) {
        groups.last.emoji.add(
          KEmoji(
            text,
            name,
            version: double.parse(version),
            tones: [
              if (rest case [final tones])
                for (final (i, tone) in tones.split(',').indexed)
                  if (tone.split(' ') case [final toneText, final toneVersion])
                    KEmoji(toneText, '$name, ${_toneNames[i]}', version: double.parse(toneVersion)),
            ],
          ),
        );
      }
    }
    return groups;
  }

  static const _toneNames = [
    'light skin tone',
    'medium-light skin tone',
    'medium skin tone',
    'medium-dark skin tone',
    'dark skin tone',
  ];
}

/// The recently used emoji, and the last skin tone chosen for each emoji that
/// has tones, for a [KEmojiPicker] opened from any text field. Kept only while
/// the app runs.
///
/// {@category Content}
class KEmojiMemory extends ChangeNotifier {
  KEmojiMemory({this.count = 20});

  /// The instance shared by every text field's picker.
  static final instance = KEmojiMemory();

  /// How many recent emoji it keeps: two rows of the picker.
  final int count;

  /// Recently used emoji, most recent first.
  List<KEmoji> get recent => _recent;
  List<KEmoji> _recent = const [];

  /// The last skin tone chosen for each emoji that has tones, keyed by the base
  /// emoji's text.
  Map<String, KEmoji> get tones => Map.unmodifiable(_tones);
  final _tones = <String, KEmoji>{};

  /// [emoji] as the picker shows it: in its last chosen skin tone.
  KEmoji shown(KEmoji emoji) => _tones[emoji.text] ?? emoji;

  /// Records [emoji] as used, or as the chosen tone of [of], which [of] is
  /// shown in from then on.
  void chose(KEmoji emoji, {KEmoji? of}) {
    if (of != null) _tones[of.text] = emoji;
    _recent = [emoji, ..._recent.where((e) => e.text != emoji.text)].take(count).toList();
    notifyListeners();
  }
}

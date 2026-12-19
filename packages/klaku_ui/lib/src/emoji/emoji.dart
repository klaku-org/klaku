import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// An emoji, as Unicode names it: what it types, the version of Unicode's
/// emoji it came in, and, for a person or a hand, it in each of the five
/// skin tones.
class KEmoji {
  const KEmoji(this.text, this.name, {this.version = 0, this.tones = const []});

  final String text;

  /// Its CLDR name, "waving hand": what a screen reader says.
  final String name;

  final double version;
  final List<KEmoji> tones;

  /// The newest emoji a system with Noto Color Emoji draws for certain, where
  /// it cannot be asked: the desktop, and Flutter's web build, which falls
  /// back on it.
  static const drawnEverywhere = 15.1;

  /// Unicode's groups of emoji, from klaku_ui's assets, read once.
  static Future<List<KEmojiGroup>> load([AssetBundle? bundle]) {
    if (bundle != null) return _read(bundle);
    return _loaded ??= _read(rootBundle);
  }

  static Future<List<KEmojiGroup>>? _loaded;

  /// Those of the groups a field offers: what [drawnEverywhere] reaches.
  static Future<List<KEmojiGroup>> drawable() =>
      _drawable ??= load().then((groups) => drawableNow = [for (final group in groups) group.upTo(drawnEverywhere)]);
  static Future<List<KEmojiGroup>>? _drawable;

  /// [drawable], once read: shown at once, without waiting a frame.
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

/// Unicode's groups of emoji, in its order: "Smileys & Emotion", "Flags".
class KEmojiGroup {
  const KEmojiGroup(this.name, this.emoji);

  final String name;
  final List<KEmoji> emoji;

  /// Only the emoji, and tones, a system that draws up to [version] can.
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

  /// The groups in a list as `tool/emoji.dart` writes it.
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

/// The emoji chosen last, and the skin tone last chosen for each emoji that
/// has them, for a [KEmojiPicker] opened from any field: kept while the app
/// runs, and no longer.
class KEmojiMemory extends ChangeNotifier {
  KEmojiMemory({this.count = 20});

  /// The one every field's picker shares.
  static final instance = KEmojiMemory();

  /// How many it keeps: two rows of the picker.
  final int count;

  /// The emoji chosen last, the latest first.
  List<KEmoji> get recent => _recent;
  List<KEmoji> _recent = const [];

  /// The skin tone last chosen for each emoji that has them, by its text.
  Map<String, KEmoji> get tones => Map.unmodifiable(_tones);
  final _tones = <String, KEmoji>{};

  /// [emoji] as the picker shows it: in the skin tone last chosen for it.
  KEmoji shown(KEmoji emoji) => _tones[emoji.text] ?? emoji;

  /// [emoji] chosen, or one of [of]'s tones, which [of] is shown in from
  /// then on.
  void chose(KEmoji emoji, {KEmoji? of}) {
    if (of != null) _tones[of.text] = emoji;
    _recent = [emoji, ..._recent.where((e) => e.text != emoji.text)].take(count).toList();
    notifyListeners();
  }
}

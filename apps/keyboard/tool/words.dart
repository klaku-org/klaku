// The word list the keyboard suggests from, `assets/words/en.txt`, made
// from the Android Open Source Project's keyboard's English (US) list
// (Apache 2.0, as LICENSE-words.txt beside it says):
//
//   curl -s 'https://android.googlesource.com/platform/packages/inputmethods/LatinIME/+/refs/heads/main/dictionaries/en_US_wordlist.combined.gz?format=TEXT' \
//     | base64 -d | gunzip > en_US.combined
//   dart run tool/words.dart en_US.combined > assets/words/en.txt
//
// Each line is a word and how common it is (0 to 255), most common first;
// then the shortcuts, `im =I'm`, a word typed for one written otherwise.
// Words rarer than [_least], marked offensive or not words, are left out;
// so are shortcuts but for those that only add an apostrophe or a capital,
// since the keyboard does not correct by itself.
import 'dart:io';

const _least = 60;

void main(List<String> args) {
  final words = <(String, int)>[];
  final shortcuts = <(String, String)>[];
  String? word;
  for (final line in File(args.single).readAsLinesSync()) {
    final fields = {
      for (final field in line.trim().split(','))
        if (field.indexOf('=') case final i when i > 0) field.substring(0, i): field.substring(i + 1),
    };
    if (line.startsWith(' word=')) {
      word = fields['word'];
      final frequency = int.parse(fields['f']!);
      final flags = fields['flags'] ?? '';
      if (frequency < _least || fields['possibly_offensive'] == 'true' || flags == 'offensive' || flags == 'nonword') {
        continue;
      }
      if (!RegExp(r"^[\p{L}'-]+$", unicode: true).hasMatch(fields['word']!)) continue;
      words.add((word!, frequency));
    } else if (line.startsWith('  shortcut=') && word != null) {
      final target = fields['shortcut']!;
      if (target.replaceAll("'", '').toLowerCase() == word.toLowerCase() && target != word) {
        shortcuts.add((word, target));
      }
    }
  }
  words.sort((a, b) => b.$2.compareTo(a.$2));
  stdout.writeAll([
    for (final (w, f) in words) '$w $f\n',
    for (final (typed, target) in shortcuts) '$typed =$target\n',
  ]);
}

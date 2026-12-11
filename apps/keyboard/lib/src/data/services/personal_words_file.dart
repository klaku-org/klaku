import 'dart:convert';
import 'dart:io' show FileSystemMoveEvent;

import 'package:file/file.dart';

import '../../domain/personal_words.dart';

/// The words learned from the person typing, in a JSON file:
/// `words.json` in the keyboard's own folder.
///
/// Read leniently: a missing or broken file is no words learned.
class PersonalWordsFile {
  PersonalWordsFile(this.file);

  final File file;

  /// An event whenever the file may have changed, by another engine than
  /// this one: the keyboard learning a word while the app is open. Watched
  /// through its folder, as it is written beside itself and moved over.
  Stream<void> get changes async* {
    await file.parent.create(recursive: true);
    final name = file.basename;
    yield* file.parent
        .watch()
        .where((event) => event.path.endsWith(name) || (event is FileSystemMoveEvent && (event.destination?.endsWith(name) ?? false)))
        .map((_) {});
  }

  Future<PersonalWords> read() async {
    try {
      if (await file.exists()) return PersonalWords.fromJson(jsonDecode(await file.readAsString()));
    } on FormatException {
      // A broken file is as good as none.
    }
    return const PersonalWords();
  }

  /// Keeps [words], written to a file beside it and moved over, so a write
  /// cut short leaves the last one whole.
  Future<void> write(PersonalWords words) async {
    await file.parent.create(recursive: true);
    final temp = file.fileSystem.file('${file.path}.tmp');
    await temp.writeAsString(const JsonEncoder.withIndent('  ').convert(words.toJson()), flush: true);
    await temp.rename(file.path);
  }
}

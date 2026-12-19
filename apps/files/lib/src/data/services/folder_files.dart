import 'dart:convert';

import 'package:file/file.dart';
import 'package:flutter/painting.dart';
import 'package:klaku_app/klaku_app.dart' show JsonFile;
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/app.dart';
import '../../domain/entry.dart';
import '../../domain/folder_layout.dart';
import 'desktop_file.dart';
import 'file_image.dart';

/// Folders on a [FileSystem], read the way Files displays them and modified on
/// the user's behalf: the real disk on desktop and phone, an in-memory one for
/// the web demo and tests. It doesn't track which folder is open or how
/// contents are sorted; the repository does that.
class FolderFiles {
  FolderFiles(this.fs, {this.iconOf, this.androidAppOf});

  final FileSystem fs;

  /// Looks up an app's icon by the name in its `.desktop` file. Null if there's
  /// no icon theme, or no matching icon.
  final ImageProvider? Function(String name)? iconOf;

  /// Looks up the Android app a `.desktop` file names with `X-Klaku-Android=`,
  /// for its icon. Null if this isn't a phone, or the app isn't installed.
  final InstalledApp? Function(String component)? androidAppOf;

  /// How many bytes of a text file are read for its tile: enough for its title
  /// and first lines.
  static const _peek = 2048;

  /// Maximum excerpt length, in characters.
  static const _excerpt = 200;

  static const _pictures = {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'};
  static const _texts = {'md', 'txt', 'markdown'};

  /// Whether [name] is shown in folder listings, i.e. it doesn't start with a
  /// dot.
  static bool isShown(String name) => !name.startsWith('.');

  /// The contents of the folder at [path], each read as its kind of entry.
  /// Empty if the folder is gone or unreadable.
  Future<List<Entry>> list(String path) async {
    final dir = fs.directory(path);
    final entries = <Entry>[];
    try {
      await for (final entity in dir.list(followLinks: true)) {
        if (!isShown(entity.basename)) continue;
        if (await read(entity) case final entry?) entries.add(entry);
      }
    } on FileSystemException {
      return entries;
    }
    return entries;
  }

  /// The names of the subfolders of [path], sorted: what a trail step's menu
  /// lists.
  Future<List<String>> folders(String path) async {
    final names = <String>[];
    try {
      await for (final entity in fs.directory(path).list(followLinks: true)) {
        if (entity is Directory && isShown(entity.basename)) names.add(entity.basename);
      }
    } on FileSystemException {
      return names;
    }
    return names..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  /// Reads one entry. Returns null if it was deleted between being listed and
  /// being read.
  Future<Entry?> read(FileSystemEntity entity) async {
    final name = entity.basename;
    try {
      final stat = await entity.stat();
      final modified = stat.modified;
      if (stat.type == FileSystemEntityType.directory) return await _folder(name, entity.path, modified);
      if (stat.type == FileSystemEntityType.notFound) return null;
      final file = fs.file(entity.path);
      final extension = _extensionOf(name);
      if (_texts.contains(extension)) return await _text(name, file, modified);
      if (_pictures.contains(extension)) {
        return PictureEntry(
          name: name,
          image: ResizeImage(FsFileImage(file), width: 480, allowUpscaling: false),
          modified: modified,
        );
      }
      if (extension == 'desktop') {
        if (await _app(name, file, modified) case final app?) return app;
      }
      return DocumentEntry(name: name, detail: sizeInWords(stat.size), modified: modified);
    } on FileSystemException {
      return null;
    }
  }

  Future<FolderEntry> _folder(String name, String path, DateTime modified) async {
    final marks = <(String, EntryMark)>[];
    var count = 0;
    try {
      await for (final entity in fs.directory(path).list(followLinks: true)) {
        final child = entity.basename;
        if (!isShown(child)) continue;
        count++;
        marks.add((child, entity is Directory ? EntryMark.folder : markOf(child)));
      }
    } on FileSystemException {
      return FolderEntry(name: name, modified: modified);
    }
    marks.sort((a, b) => a.$1.toLowerCase().compareTo(b.$1.toLowerCase()));
    return FolderEntry(
      name: name,
      count: count,
      contents: [for (final (_, mark) in marks.take(KFileTile.shownContents)) mark],
      modified: modified,
    );
  }

  Future<TextEntry> _text(String name, File file, DateTime modified) async {
    final bytes = <int>[];
    await for (final chunk in file.openRead(0, _peek)) {
      bytes.addAll(chunk);
    }
    final (:title, :excerpt) = peekText(utf8.decode(bytes, allowMalformed: true));
    return TextEntry(name: name, title: title, excerpt: excerpt, modified: modified);
  }

  Future<AppEntry?> _app(String name, File file, DateTime modified) async {
    final entry = DesktopFile.parse(await file.readAsString());
    if (entry == null || entry.hidden) return null;
    final android = entry.android == null ? null : androidAppOf?.call(entry.android!);
    final image = android?.image ?? (entry.icon == null ? null : iconOf?.call(entry.icon!));
    return AppEntry(
      name: name,
      label: entry.name,
      icon: image == null ? KIcons.appWindow : null,
      image: image,
      tinted: android?.tinted ?? true,
      colourImage: android?.colourImage,
      android: entry.android,
      modified: modified,
    );
  }

  /// The mark for a file shown on a folder's tile, from its name alone.
  static EntryMark markOf(String name) {
    final extension = _extensionOf(name);
    if (_texts.contains(extension)) return EntryMark.text;
    if (_pictures.contains(extension)) return EntryMark.picture;
    if (extension == 'desktop') return EntryMark.app;
    return EntryMark.document;
  }

  static String _extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  /// A text file's title (its first line, if that's a `# ` heading) and an
  /// excerpt of what follows as a single line, with markdown syntax removed.
  static ({String? title, String excerpt}) peekText(String text) {
    final lines = const LineSplitter().convert(text).map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    String? title;
    if (lines.isNotEmpty && lines.first.startsWith('# ')) title = lines.removeAt(0).substring(2).trim();
    final words = lines
        .map((l) => l.replaceFirst(RegExp(r'^(#+|[-*+]|\d+\.|>)\s+'), '').replaceFirst(RegExp(r'^\[[ xX]\]\s+'), ''))
        .join(' ');
    return (title: title, excerpt: words.length > _excerpt ? '${words.substring(0, _excerpt).trimRight()}…' : words);
  }

  /// A human-readable file size, e.g. `24 KB` or `3.1 MB`.
  static String sizeInWords(int bytes) {
    const units = ['bytes', 'KB', 'MB', 'GB', 'TB'];
    var size = bytes.toDouble();
    var unit = 0;
    while (size >= 1000 && unit < units.length - 1) {
      size /= 1000;
      unit++;
    }
    if (unit == 0) return bytes == 1 ? '1 byte' : '$bytes bytes';
    return '${size < 10 ? size.toStringAsFixed(1) : size.round()} ${units[unit]}';
  }

  /// A name not yet used in [folder]: [name], or `name 2`, `name 3`, … with the
  /// number before the extension.
  Future<String> freeName(String folder, String name) async {
    final dot = name.lastIndexOf('.');
    final stem = dot <= 0 ? name : name.substring(0, dot);
    final extension = dot <= 0 ? '' : name.substring(dot);
    var candidate = name;
    for (var n = 2; await fs.type(fs.path.join(folder, candidate)) != FileSystemEntityType.notFound; n++) {
      candidate = '$stem $n$extension';
    }
    return candidate;
  }

  /// Creates a folder in [folder] and returns its name: [name], or the next
  /// free variant.
  Future<String> newFolder(String folder, String name) async {
    final free = await freeName(folder, name);
    await fs.directory(fs.path.join(folder, free)).create();
    return free;
  }

  /// Creates an empty note in [folder] and returns its name.
  Future<String> newNote(String folder, {String name = 'Untitled.md'}) async {
    final free = await freeName(folder, name);
    await fs.file(fs.path.join(folder, free)).create();
    return free;
  }

  /// Adds [app] to [folder] as a `.desktop` file named after it, and returns
  /// the file name.
  Future<String> newApp(String folder, DesktopFile app) async {
    final free = await freeName(folder, '${app.name.replaceAll('/', ' ')}.desktop');
    await fs.file(fs.path.join(folder, free)).writeAsString(app.text, flush: true);
    return free;
  }

  /// Renames [from] in [folder] to [to]. Fails if [to] is taken or isn't a
  /// valid name.
  Future<void> rename(String folder, String from, String to) async {
    if (to.isEmpty || to.contains('/') || to == '.' || to == '..') {
      throw FolderFilesException('“$to” is not a name a file can have.');
    }
    if (to == from) return;
    final target = fs.path.join(folder, to);
    if (await fs.type(target) != FileSystemEntityType.notFound) {
      throw FolderFilesException('Something called “$to” is already here.');
    }
    await _entity(fs.path.join(folder, from)).rename(target);
  }

  /// Moves [names] from [folder] into [to], each under a free name there.
  /// Returns each item's (from, to) paths, for undoing the move.
  Future<List<(String, String)>> move(String folder, Iterable<String> names, String to) async {
    if (fs.path.equals(folder, to)) return const [];
    final moved = <(String, String)>[];
    for (final name in names) {
      final from = fs.path.join(folder, name);
      if (fs.path.isWithin(from, to) || fs.path.equals(from, to)) {
        throw FolderFilesException('“$name” cannot go inside itself.');
      }
      final there = fs.path.join(to, await freeName(to, name));
      await _entity(from).rename(there);
      moved.add((from, there));
    }
    return moved;
  }

  /// Moves the item at [from] back to [to], unless something else is there now.
  Future<void> putBack(String from, String to) async {
    if (await fs.type(to) != FileSystemEntityType.notFound) {
      throw FolderFilesException('Something else is where “${fs.path.basename(to)}” was.');
    }
    await _entity(from).rename(to);
  }

  FileSystemEntity _entity(String path) => fs.isDirectorySync(path) ? fs.directory(path) : fs.file(path);

  /// The hidden file in which a folder stores its tile arrangement.
  static const layoutName = '.layout.json';

  /// How [folder]'s tiles are arranged. Empty if it was never arranged, or the
  /// file is unreadable.
  Future<FolderLayout> readLayout(String folder) async => FolderLayout.fromJson(await _layoutFile(folder).read());

  /// Saves [layout] in [folder]. Does not recreate the folder if it's been
  /// deleted.
  Future<void> writeLayout(String folder, FolderLayout layout) => _layoutFile(folder).write(layout.toJson());

  JsonFile _layoutFile(String folder) => JsonFile(fs.file(fs.path.join(folder, layoutName)), makesFolder: false);

  /// Emits when something in [path] changes: created, written, renamed or
  /// deleted. On a file system that can't watch, it never emits.
  Stream<void> watch(String path) async* {
    final Stream<FileSystemEvent> events;
    try {
      events = fs.directory(path).watch();
    } on UnsupportedError {
      return;
    } on FileSystemException {
      return;
    }
    yield* events.map((_) {});
  }
}

/// A folder change that couldn't be made, with a message for display.
class FolderFilesException implements Exception {
  FolderFilesException(this.message);

  final String message;

  @override
  String toString() => message;
}

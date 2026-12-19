import 'dart:convert';

import 'package:file/file.dart';
import 'package:flutter/painting.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/app.dart';
import '../../domain/entry.dart';
import '../../domain/folder_layout.dart';
import 'desktop_file.dart';
import 'file_image.dart';

/// Folders on a [FileSystem], read as Files shows them, and changed as a
/// person asks: the disk's on the desktop and the phone, one in memory for
/// the web demo and tests. Nothing about which folder is open, or how what
/// is in it is ordered: the repository's.
class FolderFiles {
  FolderFiles(this.fs, {this.iconOf, this.androidAppOf});

  final FileSystem fs;

  /// An app's icon as a picture, by the name its `.desktop` file gives;
  /// none where there is no theme to look in, or it has none.
  final ImageProvider? Function(String name)? iconOf;

  /// The Android app a `.desktop` file names by `X-Klaku-Android=`, for its
  /// icon; none where this is not a phone, or it is not installed.
  final InstalledApp? Function(String component)? androidAppOf;

  /// How much of a text is read for its tile: its title and first lines.
  static const _peek = 2048;

  /// How long an excerpt runs.
  static const _excerpt = 200;

  static const _pictures = {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'};
  static const _texts = {'md', 'txt', 'markdown'};

  /// A name shown in a folder: not hidden, as a dot starts it.
  static bool isShown(String name) => !name.startsWith('.');

  /// What is in the folder at [path], each read as what it is; nothing
  /// where the folder is gone or cannot be read.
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

  /// The names of the folders in [path], by name: what a step of the trail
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

  /// One thing, read as what it is; null where it is gone between being
  /// listed and read.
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

  /// A file's mark by its name alone, for a folder's tile.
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

  /// A text's title, its first line where that is a `# ` heading, and what
  /// follows it as one line of words, its markdown marks taken off.
  static ({String? title, String excerpt}) peekText(String text) {
    final lines = const LineSplitter().convert(text).map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    String? title;
    if (lines.isNotEmpty && lines.first.startsWith('# ')) title = lines.removeAt(0).substring(2).trim();
    final words = lines
        .map((l) => l.replaceFirst(RegExp(r'^(#+|[-*+]|\d+\.|>)\s+'), '').replaceFirst(RegExp(r'^\[[ xX]\]\s+'), ''))
        .join(' ');
    return (title: title, excerpt: words.length > _excerpt ? '${words.substring(0, _excerpt).trimRight()}…' : words);
  }

  /// A size as people say it: `24 KB`, `3.1 MB`.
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

  /// A name not yet taken in [folder]: [name], or `name 2`, `name 3`,
  /// before its extension.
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

  /// Makes a folder in [folder]; its name, which is [name] or the next free.
  Future<String> newFolder(String folder, String name) async {
    final free = await freeName(folder, name);
    await fs.directory(fs.path.join(folder, free)).create();
    return free;
  }

  /// Makes an empty note in [folder]; its name.
  Future<String> newNote(String folder, {String name = 'Untitled.md'}) async {
    final free = await freeName(folder, name);
    await fs.file(fs.path.join(folder, free)).create();
    return free;
  }

  /// Puts [app] in [folder] as a `.desktop` file named for it; its name.
  Future<String> newApp(String folder, DesktopFile app) async {
    final free = await freeName(folder, '${app.name.replaceAll('/', ' ')}.desktop');
    await fs.file(fs.path.join(folder, free)).writeAsString(app.text, flush: true);
    return free;
  }

  /// Renames [from] in [folder] to [to]. Fails where [to] is taken, or not
  /// a name.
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

  /// Moves [names] from [folder] into [to], each under a free name there;
  /// where each went, from where, to put them back by.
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

  /// Moves what is at [from] back to [to], unless something has taken its
  /// place.
  Future<void> putBack(String from, String to) async {
    if (await fs.type(to) != FileSystemEntityType.notFound) {
      throw FolderFilesException('Something else is where “${fs.path.basename(to)}” was.');
    }
    await _entity(from).rename(to);
  }

  FileSystemEntity _entity(String path) => fs.isDirectorySync(path) ? fs.directory(path) : fs.file(path);

  /// The hidden file a folder keeps its arrangement in.
  static const layoutName = '.layout.json';

  /// How [folder]'s tiles are arranged; as none is, where it has not been,
  /// or its file cannot be read.
  Future<FolderLayout> readLayout(String folder) async {
    try {
      return FolderLayout.fromJson(jsonDecode(await fs.file(fs.path.join(folder, layoutName)).readAsString()));
    } on FileSystemException {
      return const FolderLayout();
    } on FormatException {
      return const FolderLayout();
    }
  }

  /// Keeps [layout] in [folder], written beside its file and moved over, so
  /// a write cut short leaves the last one whole.
  Future<void> writeLayout(String folder, FolderLayout layout) async {
    final temp = fs.file(fs.path.join(folder, '.tmp'));
    await temp.writeAsString(const JsonEncoder.withIndent('  ').convert(layout.toJson()), flush: true);
    await temp.rename(fs.path.join(folder, layoutName));
  }

  /// That something in [path] changed: made, written, renamed, deleted. A
  /// file system that cannot watch says nothing, as when nothing changes.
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

/// A change to a folder that could not be made, in words to show.
class FolderFilesException implements Exception {
  FolderFilesException(this.message);

  final String message;

  @override
  String toString() => message;
}

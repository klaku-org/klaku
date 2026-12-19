import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// An item in a folder as Files shows it: a file or folder, identified by
/// [name], its file name, which is unique within the folder. Its contents are
/// read beforehand, so views only draw it and never read files.
@immutable
sealed class Entry {
  const Entry({required this.name, this.modified, this.swatch});

  /// The file name as the user named it, including the extension.
  final String name;

  /// When it was last modified, if known.
  final DateTime? modified;

  /// The tile color the user chose, or null to use its kind's default.
  final KSwatchName? swatch;

  /// A one-word description of its kind, for a table's Kind column.
  String get kind;

  /// This entry with [swatch] as its tile color, as set by the folder's layout.
  Entry withSwatch(KSwatchName? swatch);

  /// The name without its extension, e.g. `Lease 2026` for `Lease 2026.pdf`. A
  /// name whose only dot is at the start is all name.
  String get stem {
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? name : name.substring(0, dot);
  }

  /// The extension in uppercase, without the dot, e.g. `PDF`. Empty if there is
  /// none.
  String get extension {
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? '' : name.substring(dot + 1).toUpperCase();
  }
}

/// A folder, with a preview of its contents.
final class FolderEntry extends Entry {
  const FolderEntry({required super.name, this.count, this.contents = const [], super.modified, super.swatch});

  /// The number of items in it, if they've been counted.
  final int? count;

  /// The kinds of its first few items, for the marks on its tile.
  final List<EntryMark> contents;

  @override
  String get kind => 'Folder';

  @override
  FolderEntry withSwatch(KSwatchName? swatch) =>
      FolderEntry(name: name, count: count, contents: contents, modified: modified, swatch: swatch);
}

/// A text file the user wrote: a note, a plain text file.
final class TextEntry extends Entry {
  const TextEntry({required super.name, required this.excerpt, this.title, super.modified, super.swatch});

  /// Its first heading, if it starts with one: a note's title.
  final String? title;

  /// The text after the title.
  final String excerpt;

  @override
  String get kind => 'Note';

  @override
  TextEntry withSwatch(KSwatchName? swatch) =>
      TextEntry(name: name, title: title, excerpt: excerpt, modified: modified, swatch: swatch);
}

/// An image: a photo or picture.
final class PictureEntry extends Entry {
  const PictureEntry({required super.name, this.image, super.modified, super.swatch});

  /// A thumbnail to show, or null to show its kind's mark until one is
  /// available.
  final ImageProvider? image;

  @override
  String get kind => 'Picture';

  @override
  PictureEntry withSwatch(KSwatchName? swatch) =>
      PictureEntry(name: name, image: image, modified: modified, swatch: swatch);
}

/// A file with pages, or any other file Files can't preview: a PDF, a
/// spreadsheet, an archive.
final class DocumentEntry extends Entry {
  const DocumentEntry({required super.name, this.detail, super.modified, super.swatch});

  /// Detail beyond its name, e.g. `3 pages`.
  final String? detail;

  @override
  String get kind => extension.isEmpty ? 'File' : extension;

  @override
  DocumentEntry withSwatch(KSwatchName? swatch) =>
      DocumentEntry(name: name, detail: detail, modified: modified, swatch: swatch);
}

/// An app placed in a folder as a file that launches it: a `.desktop` file, as
/// desktops store them.
final class AppEntry extends Entry {
  const AppEntry({
    required super.name,
    required this.label,
    this.icon,
    this.image,
    this.tinted = true,
    this.colourImage,
    this.android,
    this.count,
    super.modified,
    super.swatch,
  }) : assert(icon != null || image != null, 'An app needs an icon or a picture of one.');

  /// The app's name, which differs from the file name.
  final String label;

  /// The Android app it launches, by component name, if it names one. This is
  /// how home knows an app is pinned.
  final String? android;

  /// Whether [image] is drawn single-color in the tile's foreground color: true
  /// for icon theme icons and Android themed icons, false for full-color
  /// Android icons.
  final bool tinted;

  /// A design system icon, for Klaku's own apps.
  final IconData? icon;

  /// The app's own icon, if it isn't a design system icon.
  final ImageProvider? image;

  /// The full-color icon when [image] is single-color; the tile takes its color
  /// from it unless one was chosen ([swatch]). Uses [image] when null.
  final ImageProvider? colourImage;

  /// A count of new things, e.g. unread messages.
  final int? count;

  @override
  String get kind => 'App';

  @override
  AppEntry withSwatch(KSwatchName? swatch) => AppEntry(
    name: name,
    label: label,
    icon: icon,
    image: image,
    tinted: tinted,
    colourImage: colourImage,
    android: android,
    count: count,
    modified: modified,
    swatch: swatch,
  );
}

/// What a folder's tile shows for each of its first few items.
enum EntryMark { folder, text, picture, document, app }

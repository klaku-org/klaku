import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// A thing in a folder, as Files shows it: a file or a folder, by its
/// [name], which is its file name and the same within a folder. What it
/// holds is read from it beforehand: the views draw it and read nothing.
@immutable
sealed class Entry {
  const Entry({required this.name, this.modified, this.swatch});

  /// Its file name, as a person named it, the extension and all.
  final String name;

  /// When it last changed, where that is known.
  final DateTime? modified;

  /// Its tile's colour, where one was chosen; its kind's when null.
  final KSwatchName? swatch;

  /// What kind of thing it is, in a word: a table's kind column.
  String get kind;

  /// Its name without the extension: `Lease 2026` for `Lease 2026.pdf`. A
  /// name that starts with its only dot is all name.
  String get stem {
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? name : name.substring(0, dot);
  }

  /// The extension, in capitals, without its dot: `PDF`; empty where
  /// there is none.
  String get extension {
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? '' : name.substring(dot + 1).toUpperCase();
  }
}

/// A folder, and a little of what is in it.
final class FolderEntry extends Entry {
  const FolderEntry({required super.name, this.count, this.contents = const [], super.modified, super.swatch});

  /// How many things are in it, where they have been counted.
  final int? count;

  /// The first few things in it, by kind, for its tile's marks.
  final List<EntryMark> contents;

  @override
  String get kind => 'Folder';
}

/// Words a person wrote: a note, a text file.
final class TextEntry extends Entry {
  const TextEntry({required super.name, required this.excerpt, this.title, super.modified, super.swatch});

  /// Its first heading, where it starts with one: a note's title.
  final String? title;

  /// Its first lines, past the title.
  final String excerpt;

  @override
  String get kind => 'Note';
}

/// A picture: a photo, an image.
final class PictureEntry extends Entry {
  const PictureEntry({required super.name, this.image, super.modified, super.swatch});

  /// A small copy of it to show; its kind's mark until there is one.
  final ImageProvider? image;

  @override
  String get kind => 'Picture';
}

/// A file of pages, or of anything else Files cannot show the inside of:
/// a PDF, a sheet, an archive.
final class DocumentEntry extends Entry {
  const DocumentEntry({required super.name, this.detail, super.modified, super.swatch});

  /// What it is beyond its name: `3 pages`.
  final String? detail;

  @override
  String get kind => extension.isEmpty ? 'File' : extension;
}

/// An app, put in a folder as a file that opens it: a `.desktop` file, as
/// the desktop keeps them.
final class AppEntry extends Entry {
  const AppEntry({required super.name, required this.label, this.icon, this.image, this.count, super.modified, super.swatch})
      : assert(icon != null || image != null, 'An app needs an icon or a picture of one.');

  /// What it is called, which is not its file's name.
  final String label;

  /// One of the design system's icons: a Klaku app's.
  final IconData? icon;

  /// The icon as the app ships it, where it is not one of the design
  /// system's.
  final ImageProvider? image;

  /// How many new things it has: messages unread.
  final int? count;

  @override
  String get kind => 'App';
}

/// What a folder's tile shows of each of the first things in it.
enum EntryMark { folder, text, picture, document, app }

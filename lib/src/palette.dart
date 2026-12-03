import 'package:flutter/widgets.dart';

/// The colours a note can be, after Microsoft Sticky Notes' seven.
///
/// Each is a sheet of paper, the darker band its commands sit on, and the ink
/// that reads on both. Charcoal is the one dark sheet, so it is the one that
/// needs light ink.
enum NoteColor {
  yellow(paper: Color(0xFFFFF7D1), band: Color(0xFFFFF2AB)),
  green(paper: Color(0xFFE4F9E0), band: Color(0xFFCBF1C4)),
  pink(paper: Color(0xFFFFE4F1), band: Color(0xFFFFCCE5)),
  purple(paper: Color(0xFFF2E6FF), band: Color(0xFFE7CFFF)),
  blue(paper: Color(0xFFE2F1FF), band: Color(0xFFCDE9FF)),
  gray(paper: Color(0xFFF3F2F1), band: Color(0xFFE1DFDD)),
  charcoal(paper: Color(0xFF696969), band: Color(0xFF494745), ink: Color(0xFFFFFFFF));

  const NoteColor({required this.paper, required this.band, this.ink = const Color(0xFF201F1E)});

  final Color paper;
  final Color band;
  final Color ink;

  /// Read leniently: a colour this version does not know is the default
  /// colour, never an error.
  static NoteColor parse(Object? name) =>
      NoteColor.values.firstWhere((c) => c.name == name, orElse: () => NoteColor.yellow);
}

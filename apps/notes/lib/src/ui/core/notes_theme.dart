import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/note_color.dart';

/// One app per window, all dressed alike, text drawn at [textScale] of its
/// designed size.
Widget notesApp(Widget home, {double textScale = 1}) => KlakuApp(
      id: 'notes',
      title: 'Klaku Notes',
      home: home,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    );

/// The design system's swatch each note colour is.
extension NoteColorSwatch on NoteColor {
  KSwatchName get swatchName => switch (this) {
        NoteColor.yellow => KSwatchName.butter,
        NoteColor.green => KSwatchName.sage,
        NoteColor.pink => KSwatchName.rose,
        NoteColor.purple => KSwatchName.lilac,
        NoteColor.blue => KSwatchName.sky,
        NoteColor.gray => KSwatchName.stone,
        NoteColor.charcoal => KSwatchName.graphite,
      };

  /// This colour as the theme of [context] has it, light or dark.
  KSwatch swatchIn(BuildContext context) => KlakuTheme.of(context).swatches[swatchName];
}

/// The note colours to choose from, [selected] ticked.
class NoteColorPicker extends StatelessWidget {
  const NoteColorPicker({required this.selected, required this.onSelected, super.key});

  final NoteColor selected;
  final ValueChanged<NoteColor> onSelected;

  @override
  Widget build(BuildContext context) => KSwatchPicker<NoteColor>(
        values: NoteColor.values,
        selected: selected,
        onSelected: onSelected,
        colorOf: (color) => color.swatchIn(context).paper,
        checkColorOf: (color) => color.swatchIn(context).ink,
        labelOf: (color) => color.name,
      );
}

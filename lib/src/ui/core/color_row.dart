import 'package:flutter/material.dart';

import '../../domain/note_color.dart';

/// The note colours as swatches, the [selected] one ticked.
class ColorRow extends StatelessWidget {
  const ColorRow({required this.selected, required this.onSelected, this.padding = const EdgeInsets.all(8), super.key});

  final NoteColor selected;
  final ValueChanged<NoteColor> onSelected;

  /// Around the swatches; each has 3px of its own besides.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final color in NoteColor.values)
            Padding(
              padding: const EdgeInsets.all(3),
              child: Semantics(
                button: true,
                selected: color == selected,
                label: color.name,
                child: InkWell(
                  onTap: () => onSelected(color),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: color.band,
                      border: Border.all(
                        color: color == selected ? const Color(0xFF201F1E) : const Color(0x33000000),
                        width: color == selected ? 2 : 1,
                      ),
                    ),
                    child: color == selected ? Icon(Icons.check, size: 16, color: color.ink) : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

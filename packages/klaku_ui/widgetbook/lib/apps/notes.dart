import 'package:flutter/widgets.dart';
import 'package:klaku_notes/views.dart';
import 'package:widgetbook/widgetbook.dart';

import 'frame.dart';

/// Klaku Notes: a note, the notes list, the settings, and the phone's storage
/// permission screen.
final notes = WidgetbookFolder(
  name: 'Notes',
  children: [
    WidgetbookComponent(
      name: 'NoteView',
      useCases: [
        WidgetbookUseCase(name: 'a note', builder: (context) => _note(context, _groceries.text)),
        WidgetbookUseCase(name: 'a note just made', builder: (context) => _note(context, '')),
      ],
    ),
    WidgetbookComponent(
      name: 'NotesListView',
      useCases: [
        WidgetbookUseCase(name: 'every note', builder: (context) => _list(context, _notes)),
        WidgetbookUseCase(name: 'no notes yet', builder: (context) => _list(context, const [])),
        WidgetbookUseCase(
          name: 'a search that finds none',
          builder: (context) => _list(context, const [], searching: true),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'SettingsView',
      useCases: [
        WidgetbookUseCase(
          name: 'every setting',
          builder: (context) {
            final desktop = context.knobs.boolean(label: 'on the desktop', initialValue: true);
            final size = context.knobs.object.dropdown<TextSize>(
              label: 'text size',
              options: TextSize.values,
              initialOption: TextSize.normal,
              labelBuilder: (s) => s.label,
            );
            return framed(
              const Size(420, 540),
              SettingsView(
                settings: Settings(textSize: size),
                notesFolder: '~/Notes',
                startsAtLogin: true,
                onDefaultColorChanged: ignore,
                onTextSizeChanged: ignore,
                // The folder and login are the desktop's; a phone's settings
                // have neither, and no frame of their own to draw.
                onChangeNotesFolder: desktop ? ignore : null,
                onStartsAtLoginChanged: desktop ? ignore : null,
                onClose: desktop ? ignore : null,
                onBeginMove: desktop ? ignore : null,
                onBeginResize: desktop ? ignore : null,
              ),
            );
          },
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'StorageAccessView',
      useCases: [
        WidgetbookUseCase(
          name: 'asking leave',
          builder: (context) => framed(phone, const StorageAccessView(notesFolder: 'Documents/Notes', onAllow: ignore)),
        ),
      ],
    ),
  ],
);

Widget _note(BuildContext context, String text) {
  final color = context.knobs.object.dropdown<NoteColor>(
    label: 'colour',
    options: NoteColor.values,
    initialOption: NoteColor.yellow,
    labelBuilder: (c) => c.name,
  );
  final active = context.knobs.boolean(label: 'focused', initialValue: true);
  final frameless = context.knobs.boolean(label: 'frameless window', initialValue: true);
  return framed(
    const Size(320, 320),
    NoteView(
      note: Note(id: 'note', text: text, color: color),
      active: active,
      onTextChanged: ignore,
      onColorChanged: ignore,
      onDelete: ignore,
      onNew: ignore,
      onClose: ignore,
      onShowList: ignore,
      onShowSettings: ignore,
      onBeginMove: frameless ? ignore : null,
      onBeginResize: frameless ? ignore : null,
    ),
  );
}

Widget _list(BuildContext context, List<Note> notes, {bool searching = false}) {
  final frameless = context.knobs.boolean(label: 'frameless window', initialValue: true);
  return framed(
    window,
    NotesListView(
      notes: notes,
      searching: searching,
      onSearch: ignore,
      onNew: ignore,
      onOpen: ignore,
      onDelete: ignore,
      onShowSettings: ignore,
      onClose: frameless ? ignore : null,
      onBeginMove: frameless ? ignore : null,
      onBeginResize: frameless ? ignore : null,
    ),
  );
}

final _now = DateTime.now();

final _groceries = Note(
  id: 'Groceries.md',
  text: '# Groceries\n- [ ] oat milk\n- [x] lemons\n- [ ] **bread**\n- [ ] something for *Friday*',
  color: NoteColor.green,
  modified: _now.subtract(const Duration(minutes: 5)),
);

/// The list's notes, oldest first, as the view model provides them.
final _notes = [
  Note(
    id: 'Book club.md',
    text: '# Book club\nChapters 4–6 by Thursday',
    color: NoteColor.purple,
    modified: _now.subtract(const Duration(days: 9)),
  ),
  Note(
    id: 'Untitled.md',
    text: 'Jane 07700 900123, call back Tuesday',
    color: NoteColor.blue,
    modified: _now.subtract(const Duration(days: 2)),
  ),
  Note(
    id: 'Markdown.md',
    text: '# Markdown\nWrite *italics*, **bold**, lists, and\n- [ ] boxes to tick',
    color: NoteColor.pink,
    modified: _now.subtract(const Duration(hours: 3)),
  ),
  _groceries,
];

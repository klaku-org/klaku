import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/note_color.dart';
import '../../domain/settings.dart';
import '../core/notes_theme.dart';

/// Every setting on one page, under a label for each part of the app, drawn
/// from [settings] alone. A change takes effect as it is made; only moving
/// the notes asks first, since it starts the app again.
class SettingsView extends StatelessWidget {
  const SettingsView({
    required this.settings,
    required this.onDefaultColorChanged,
    required this.onTextSizeChanged,
    this.notesFolder = '',
    this.startsAtLogin = false,
    this.onChangeNotesFolder,
    this.onStartsAtLoginChanged,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  final Settings settings;

  /// The folder the notes are in, as it reads: `~/Notes`.
  final String notesFolder;

  /// Whether the app starts at login.
  final bool startsAtLogin;

  final ValueChanged<NoteColor> onDefaultColorChanged;
  final ValueChanged<TextSize> onTextSizeChanged;

  /// Asks where the notes should go; the folder is left out without it, as
  /// in the web demo.
  final VoidCallback? onChangeNotesFolder;

  /// Starting at login turned on or off; left out without it, as on a phone.
  final ValueChanged<bool>? onStartsAtLoginChanged;

  /// What a frameless window needs in place of a frame, as on the notes
  /// list; each is left out when null.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  Widget build(BuildContext context) {
    Widget page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WindowTitle(title: 'settings', onDragStart: onBeginMove, onClose: onClose),
        const KDivider(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: KSpace.s24),
            children: [
              if (onChangeNotesFolder case final change?) ...[
                const KSectionLabel('Notes'),
                KListRow(
                  title: const Text('Notes folder'),
                  subtitle: Text(notesFolder),
                  trailing: KButton(label: 'Change…', onPressed: change),
                ),
              ],
              const KSectionLabel('Appearance'),
              KSetting(
                title: 'Colour of new notes',
                child: NoteColorPicker(selected: settings.defaultColor, onSelected: onDefaultColorChanged),
              ),
              KSetting(
                title: 'Text size',
                child: KSegmented<TextSize>(
                  label: 'Text size',
                  segments: [for (final size in TextSize.values) KSegment(value: size, label: size.label)],
                  selected: settings.textSize,
                  onChanged: onTextSizeChanged,
                ),
              ),
              if (onStartsAtLoginChanged case final setStartsAtLogin?) ...[
                const KSectionLabel('Startup'),
                KListRow(
                  title: const Text('Start at login'),
                  subtitle: const Text('Reopens the notes you left open'),
                  semanticsToggled: startsAtLogin,
                  onPressed: () => setStartsAtLogin(!startsAtLogin),
                  trailing: ExcludeSemantics(
                    child: KSwitch(value: startsAtLogin, onChanged: setStartsAtLogin),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    page = KNarrowest(child: page);
    if (onBeginResize case final resize?) page = ResizeFrame(enabled: true, onResize: resize, child: page);
    return page;
  }
}

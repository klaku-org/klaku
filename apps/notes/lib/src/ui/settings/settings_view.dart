import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/note_color.dart';
import '../../domain/settings.dart';
import '../core/notes_theme.dart';

/// All settings on one page, one row each, drawn from [settings] alone. Changes
/// take effect immediately; only moving the notes asks first, since it restarts
/// the app.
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

  /// The notes folder, abbreviated for display, e.g. `~/Notes`.
  final String notesFolder;

  final bool startsAtLogin;

  final ValueChanged<NoteColor> onDefaultColorChanged;
  final ValueChanged<TextSize> onTextSizeChanged;

  /// Asks where to store the notes. The folder row is omitted when null, as in
  /// the web demo.
  final VoidCallback? onChangeNotesFolder;

  /// Turns starting at login on or off. Omitted when null, as on a phone.
  final ValueChanged<bool>? onStartsAtLoginChanged;

  /// What a frameless window needs instead of a frame, as on the notes list.
  /// Each is omitted when null.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  Widget build(BuildContext context) {
    // Under a finger settings is a page left by back; in a window, closed.
    final touch = KlakuTheme.of(context).density != KDensity.compact;
    Widget page = AppScreen(
      title: 'settings',
      onBack: touch ? onClose : null,
      onClose: onClose,
      onDragStart: onBeginMove,
      body: (context, heading) => ListView(
        padding: const EdgeInsets.only(bottom: KSpace.s24),
        children: [
          ?heading,
          if (onChangeNotesFolder case final change?)
            KListRow(
              title: const Text('Notes folder'),
              subtitle: Text(notesFolder),
              trailing: KButton(label: 'Change', onPressed: change),
            ),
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
          if (onStartsAtLoginChanged case final setStartsAtLogin?)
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
      ),
    );
    page = KNarrowest(child: page);
    if (onBeginResize case final resize?) page = ResizeFrame(enabled: true, onResize: resize, child: page);
    return page;
  }
}

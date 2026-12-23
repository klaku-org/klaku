/// What a Klaku app is built with: its spec and platform, its root widget
/// ([KlakuApp]), its view models and settings, and, re-exported so an app
/// imports one library, the design system and the window it draws in.
library;

export 'package:klaku_agent/klaku_agent.dart'
    show
        AppCommand,
        AppEntity,
        Argument,
        BoolArg,
        CommandArg,
        CommandArgs,
        CommandEffect,
        CommandError,
        EntityArg,
        IntArg,
        StringArg;
export 'package:klaku_ui/klaku_ui.dart';
export 'package:klaku_window/klaku_window.dart';

export 'src/app.dart';
export 'src/appearance.dart';
export 'src/ask_for_access.dart';
export 'src/capability.dart';
export 'src/folder_layout.dart';
export 'src/json_file.dart';
export 'src/platform.dart' hide klakuSettings;
export 'src/prefs.dart';
export 'src/settings.dart';
export 'src/spec.dart';
export 'src/view_model.dart';

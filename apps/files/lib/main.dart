import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'src/ui/folder/folder_state.dart';
import 'src/ui/folder/folder_view.dart';

// The views come first, drawn in the Widgetbook from values; the folders
// they are read from, and the pages over them, come next.
void main() => runApp(KlakuApp(
      id: 'files',
      title: 'Klaku Files',
      home: FolderView(state: const FolderState(name: 'Desktop'), onOpen: (_) {}, onGo: (_) {}),
    ));

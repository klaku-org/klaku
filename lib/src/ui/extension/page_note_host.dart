import 'package:flutter/widgets.dart';
import 'package:remote_embedder/remote_embedder.dart';

import '../../domain/note_edge.dart';
import '../core/note_host.dart';

/// A note shown in a frame on a web page.
///
/// The frame is the page's to move: grabbing a handle hands the pointer to
/// the `<remote-flutter-view>` showing this note, which reports the drag to
/// the content script that placed the frame.
class PageNoteHost extends ChangeNotifier implements NoteHost {
  /// A frame cannot tell the engine it has focus, so a note's commands show
  /// on hover alone.
  @override
  bool get isActive => false;

  @override
  bool get canDrag => true;

  @override
  void beginMove(BuildContext context) => RemoteEmbedder.beginHostDrag(context);

  @override
  void beginResize(BuildContext context, NoteEdge edge) => RemoteEmbedder.beginHostDrag(context, switch (edge) {
        NoteEdge.northWest => HostEdge.nw,
        NoteEdge.north => HostEdge.n,
        NoteEdge.northEast => HostEdge.ne,
        NoteEdge.west => HostEdge.w,
        NoteEdge.east => HostEdge.e,
        NoteEdge.southWest => HostEdge.sw,
        NoteEdge.south => HostEdge.s,
        NoteEdge.southEast => HostEdge.se,
      });

  /// A frame has no title anyone sees.
  @override
  void setTitle(String title) {}
}

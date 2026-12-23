import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../folder/folder_view_model.dart';
import '../strings.dart';

/// The toast that shows [notice], for a [ViewModelScope]'s `toast`.
KToast noticeToast(BuildContext context, FilesNotice notice) {
  final strings = stringsOf(context);
  String what(int count, String? name) => name ?? strings.items(count);
  return KToast(
    message: switch (notice) {
      CouldNotOpen(:final name, :final detail) => strings.couldNotOpen(name, detail),
      CouldNotStart(:final app, :final detail) => strings.couldNotStart(app, detail),
      Pinned(:final app) => strings.pinned(app),
      CouldNotPin(:final app, :final detail) => strings.couldNotPin(app, detail),
      CouldNotKeepSettings(:final detail) => strings.couldNotKeepSettings(detail),
      CanBeTakenOut(:final device) => strings.canBeTakenOut(device),
      CouldNotEject(:final device, :final detail) => strings.couldNotEject(device, detail),
      CouldNotTrash(:final name, :final detail) => strings.couldNotTrash(name, detail),
      MovedToTrash(:final count, :final name) => strings.movedToTrash(what(count, name)),
      Moved(:final count, :final name, :final to) => strings.moved(what(count, name), to ?? strings.home),
      CannotDo(:final problem, :final name) => strings.cannot(problem.name, name),
      CouldNotMove(:final detail) => strings.couldNotMove(detail),
      CouldNotPutBack(:final name, :final detail) => strings.couldNotPutBack(name, detail),
      Failed(:final detail) => strings.failed(detail),
    },
    action: notice.onUndo == null ? null : strings.undo,
    onAction: notice.onUndo,
  );
}

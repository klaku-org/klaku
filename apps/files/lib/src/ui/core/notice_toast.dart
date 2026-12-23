import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../folder/folder_view_model.dart';

/// The toast that shows [notice], for a [ViewModelScope]'s `toast`.
KToast noticeToast(BuildContext context, FilesNotice notice) =>
    KToast(message: notice.message, action: notice.action, onAction: notice.onAction);

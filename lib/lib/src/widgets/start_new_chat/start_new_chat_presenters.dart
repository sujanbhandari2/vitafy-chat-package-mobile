import 'package:flutter/material.dart';

import '../../models/messenger_group_create_request.dart';
import '../../models/messenger_start_new_chat.dart';
import '../../models/messenger_user.dart';

/// Presents [MessengerStartNewChatPicker] using the package default bottom sheet.
Future<void> presentDefaultStartNewChatBottomSheet({
  required BuildContext context,
  required MessengerStartNewChatOpenRequest request,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => request.buildPicker(),
  );
}

/// Presents the start-new-chat picker via [presenter] or the default bottom sheet.
Future<void> presentMessengerStartNewChat({
  required BuildContext context,
  required MessengerStartNewChatMode mode,
  required Widget Function() buildPicker,
  required Future<void> Function(MessengerUser user) onOpenDirectChat,
  Future<void> Function(MessengerGroupCreateRequest request)?
      onCreateGroupRequested,
  Future<void> Function(List<MessengerUser> selectedUsers)?
      onCreateGroupSelected,
  MessengerStartNewChatPresenter? presenter,
  double? topSafeInset,
}) {
  final request = MessengerStartNewChatOpenRequest(
    mode: mode,
    buildPicker: buildPicker,
    onOpenDirectChat: onOpenDirectChat,
    onCreateGroupRequested: onCreateGroupRequested,
    onCreateGroupSelected: onCreateGroupSelected,
  );
  if (presenter != null) {
    return presenter(context, request);
  }
  return presentDefaultStartNewChatBottomSheet(
    context: context,
    request: request,
  );
}
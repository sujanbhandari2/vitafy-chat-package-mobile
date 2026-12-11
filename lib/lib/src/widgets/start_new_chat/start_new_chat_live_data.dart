import '../../models/messenger_user.dart';

/// Live snapshot for [MessengerStartNewChatPicker] while it is open.
class MessengerStartNewChatSheetLiveData {
  const MessengerStartNewChatSheetLiveData({
    required this.sortedUsers,
    required this.isUsersLoading,
    required this.openingDirectUserId,
    required this.isCreatingGroup,
    required this.directoryHasMore,
    required this.directoryLoadingMore,
  });

  final List<MessengerUser> sortedUsers;
  final bool isUsersLoading;
  final String openingDirectUserId;
  final bool isCreatingGroup;
  final bool directoryHasMore;
  final bool directoryLoadingMore;
}

/// Avoid treating every row as "opening" when both ids are empty (`'' == ''`).
bool messengerStartNewChatIsDirectOpenBusy(
  String openingDirectUserId,
  String userId,
) {
  final open = openingDirectUserId.trim();
  final uid = userId.trim();
  if (open.isEmpty || uid.isEmpty) {
    return false;
  }
  return open == uid;
}
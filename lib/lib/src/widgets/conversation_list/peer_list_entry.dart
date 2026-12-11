import '../../models/messenger_user.dart';

class PeerListEntry {
  const PeerListEntry({
    required this.user,
    required this.messagePreview,
    required this.hasUnread,
    required this.isInSelectedConversation,
    this.isConversationRow = false,
    this.useGroupAvatar = false,
    this.groupAvatarUsers = const [],
    this.conversationId,
  });

  final MessengerUser user;
  final String messagePreview;
  final bool hasUnread;
  final bool isInSelectedConversation;
  final bool isConversationRow;
  final bool useGroupAvatar;
  final List<MessengerUser> groupAvatarUsers;

  /// When known (peer came from a conversation row), open via [MessengerConversationList.onSelectConversation].
  final String? conversationId;
}
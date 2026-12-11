import '../internal/json_helpers.dart';

/// Most recent reaction snapshot for conversation-list previews.
class LatestReaction {
  const LatestReaction({
    required this.id,
    required this.messageId,
    required this.chatUserId,
    required this.reactionType,
    required this.userName,
    required this.createdAt,
  });

  final String id;
  final String messageId;
  final String chatUserId;
  final String reactionType;
  final String userName;
  final DateTime createdAt;

  factory LatestReaction.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    final userMap = rawUser is Map ? Map<String, dynamic>.from(rawUser) : null;
    final chatUserId = chatTrimToNull(json['chatUserId'] ??
            json['chat_user_id'] ??
            json['userId'] ??
            json['user_id'] ??
            userMap?['id']) ??
        '';
    final userName = chatTrimToNull(json['userName'] ??
            json['user_name'] ??
            userMap?['name'] ??
            userMap?['username'] ??
            userMap?['email']) ??
        '';
    return LatestReaction(
      id: chatTrimToNull(json['id']) ?? '',
      messageId: chatTrimToNull(json['messageId'] ?? json['message_id']) ?? '',
      chatUserId: chatUserId,
      reactionType:
          chatTrimToNull(json['reactionType'] ?? json['reaction_type']) ?? '👍',
      userName: userName,
      createdAt: DateTime.tryParse(
            chatTrimToNull(json['createdAt'] ?? json['created_at']) ?? '',
          ) ??
          DateTime.now(),
    );
  }
}
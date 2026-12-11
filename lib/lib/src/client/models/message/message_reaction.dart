import 'chat_message_sender.dart';

class MessageReaction {
  const MessageReaction({
    required this.id,
    required this.messageId,
    required this.userId,
    required this.reactionType,
    this.conversationId,
    this.createdAt,
    this.user,
  });

  final String id;
  final String messageId;
  final String userId;
  final String reactionType;
  final String? conversationId;
  final DateTime? createdAt;
  final ChatMessageSender? user;

  factory MessageReaction.fromJson(Map<String, dynamic> json) {
    final rawReaction = json['reactionType']?.toString() ??
        json['reaction_type']?.toString() ??
        json['emoji']?.toString() ??
        '👍';
    final rawUser = json['user'] ?? json['chatUser'];
    final userMap = rawUser is Map ? Map<String, dynamic>.from(rawUser) : null;
    return MessageReaction(
      id: json['id']?.toString() ?? '',
      messageId:
          json['messageId']?.toString() ?? json['message_id']?.toString() ?? '',
      userId: json['userId']?.toString() ??
          json['chatUserId']?.toString() ??
          json['user_id']?.toString() ??
          json['chat_user_id']?.toString() ??
          userMap?['id']?.toString() ??
          '',
      reactionType: rawReaction.trim().isEmpty ? '👍' : rawReaction.trim(),
      conversationId: json['conversationId']?.toString() ??
          json['conversation_id']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          (json['createdAtMs'] is num
              ? DateTime.fromMillisecondsSinceEpoch(
                  (json['createdAtMs'] as num).toInt(),
                )
              : null) ??
          (json['created_at_ms'] is num
              ? DateTime.fromMillisecondsSinceEpoch(
                  (json['created_at_ms'] as num).toInt(),
                )
              : null),
      user: rawUser is Map
          ? ChatMessageSender.fromJson(Map<String, dynamic>.from(rawUser))
          : null,
    );
  }

  MessageReaction copyWith({String? conversationId}) {
    return MessageReaction(
      id: id,
      messageId: messageId,
      userId: userId,
      reactionType: reactionType,
      conversationId: conversationId ?? this.conversationId,
      createdAt: createdAt,
      user: user,
    );
  }
}
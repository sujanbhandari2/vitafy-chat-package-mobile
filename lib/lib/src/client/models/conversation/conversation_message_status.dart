import '../internal/json_helpers.dart';

/// Per-user read/delivery pointers for a conversation.
class ConversationMessageStatus {
  const ConversationMessageStatus({
    required this.userId,
    this.lastReadMessageId,
    this.lastDeliveredMessageId,
  });

  final String userId;
  final String? lastReadMessageId;
  final String? lastDeliveredMessageId;

  factory ConversationMessageStatus.fromJson(Map<String, dynamic> json) {
    final userId = (json['userId'] ??
            json['chatUserId'] ??
            json['chat_user_id'] ??
            json['user_id'] ??
            '')
        .toString()
        .trim();
    String? readId = chatTrimToNull(json['lastReadMessageId'] ??
        json['last_read_message_id'] ??
        json['lastReadId'] ??
        json['last_read_id']);
    String? deliveredId = chatTrimToNull(json['lastDeliveredMessageId'] ??
        json['last_delivered_message_id'] ??
        json['lastDeliveredId'] ??
        json['last_delivered_id']);
    return ConversationMessageStatus(
      userId: userId,
      lastReadMessageId: readId,
      lastDeliveredMessageId: deliveredId,
    );
  }
}
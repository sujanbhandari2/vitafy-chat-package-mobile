import '../models/chat_message.dart';

class ConversationMessageEvent {
  const ConversationMessageEvent({
    required this.conversationId,
    required this.message,
    this.unreadCount,
    this.unread,
  });

  final String conversationId;
  final ChatMessage message;
  final int? unreadCount;
  final int? unread;

  factory ConversationMessageEvent.fromJson(Map<String, dynamic> json) {
    int? parseNullableInt(Object? raw) {
      if (raw == null) {
        return null;
      }
      if (raw is int) {
        return raw;
      }
      if (raw is num) {
        return raw.toInt();
      }
      return int.tryParse(raw.toString());
    }

    final rawMessage = json['message'];
    final Map<String, dynamic> messageJson;
    if (rawMessage is Map) {
      messageJson = Map<String, dynamic>.from(rawMessage);
    } else if (json['id'] != null) {
      // Flat message payload (no envelope).
      messageJson = Map<String, dynamic>.from(json);
    } else {
      messageJson = const <String, dynamic>{};
    }

    final conversationId = json['conversationId']?.toString() ??
        json['conversation_id']?.toString() ??
        messageJson['conversationId']?.toString() ??
        messageJson['conversation_id']?.toString() ??
        '';

    return ConversationMessageEvent(
      conversationId: conversationId,
      message: ChatMessage.fromJson(messageJson),
      unreadCount: parseNullableInt(json['unreadCount']),
      unread: parseNullableInt(json['unread']),
    );
  }
}
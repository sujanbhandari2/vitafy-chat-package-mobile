import '../models/conversation.dart';

class ConversationCreatedEvent {
  const ConversationCreatedEvent({
    required this.conversation,
    required this.unreadCount,
  });

  final Conversation conversation;
  final int unreadCount;

  factory ConversationCreatedEvent.fromJson(Map<String, dynamic> json) {
    int parseInt(Object? raw) {
      if (raw is int) {
        return raw;
      }
      if (raw is num) {
        return raw.toInt();
      }
      return int.tryParse(raw?.toString() ?? '') ?? 0;
    }

    final rawConversation = json['conversation'];
    return ConversationCreatedEvent(
      conversation: Conversation.fromJson(
        Map<String, dynamic>.from(rawConversation as Map? ?? const {}),
      ),
      unreadCount: parseInt(json['unreadCount']),
    );
  }
}
import '../models/chat_message.dart';

class MessageEditedEvent {
  const MessageEditedEvent({
    required this.conversationId,
    required this.message,
  });

  final String conversationId;
  final ChatMessage message;

  factory MessageEditedEvent.fromJson(Map<String, dynamic> json) {
    final rawMessage = json['message'];
    return MessageEditedEvent(
      conversationId: json['conversationId']?.toString() ??
          json['conversation_id']?.toString() ??
          '',
      message: ChatMessage.fromJson(
        Map<String, dynamic>.from(rawMessage as Map? ?? const {}),
      ),
    );
  }
}
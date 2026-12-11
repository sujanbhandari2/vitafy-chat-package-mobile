import '../internal/json_helpers.dart';
import 'chat_message_sender.dart';
import 'message_type.dart';

class ReplyToMessage {
  const ReplyToMessage({
    required this.id,
    required this.senderId,
    required this.type,
    required this.content,
    required this.createdAt,
    this.sender,
  });

  final String id;
  final String senderId;
  final MessageType type;
  final String content;
  final DateTime createdAt;
  final ChatMessageSender? sender;

  factory ReplyToMessage.fromJson(Map<String, dynamic> json) {
    return ReplyToMessage(
      id: json['id']?.toString() ?? '',
      senderId: json['senderId']?.toString() ?? '',
      type: parseMessageType(json['type']?.toString() ?? 'TEXT'),
      content: chatStringContentFromJson(json['content']),
      createdAt: DateTime.parse(
        json['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      sender: json['sender'] is Map
          ? ChatMessageSender.fromJson(
              Map<String, dynamic>.from(json['sender'] as Map),
            )
          : null,
    );
  }
}
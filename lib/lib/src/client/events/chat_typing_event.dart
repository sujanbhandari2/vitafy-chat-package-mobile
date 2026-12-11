class ChatTypingEvent {
  const ChatTypingEvent({
    required this.conversationId,
    required this.userId,
    this.name,
  });

  final String conversationId;
  final String userId;
  final String? name;

  factory ChatTypingEvent.fromJson(Map<String, dynamic> json) {
    return ChatTypingEvent(
      conversationId: json['conversationId']?.toString() ??
          json['conversation_id']?.toString() ??
          '',
      userId: json['userId']?.toString() ??
          json['user_id']?.toString() ??
          json['chatUserId']?.toString() ??
          '',
      name: json['name']?.toString(),
    );
  }
}
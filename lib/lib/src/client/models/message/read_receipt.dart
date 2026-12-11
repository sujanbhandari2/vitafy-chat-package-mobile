class ReadReceipt {
  const ReadReceipt({
    required this.id,
    required this.messageId,
    required this.userId,
    required this.readAt,
    this.conversationId,
  });

  final String id;
  final String messageId;
  final String userId;
  final DateTime readAt;
  final String? conversationId;

  factory ReadReceipt.fromJson(Map<String, dynamic> json) {
    return ReadReceipt(
      id: json['id']?.toString() ?? '',
      messageId:
          json['messageId']?.toString() ?? json['message_id']?.toString() ?? '',
      userId: json['userId']?.toString() ??
          json['chatUserId']?.toString() ??
          json['user_id']?.toString() ??
          '',
      readAt: DateTime.parse(
        json['readAt']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      conversationId: json['conversationId']?.toString() ??
          json['conversation_id']?.toString(),
    );
  }
}
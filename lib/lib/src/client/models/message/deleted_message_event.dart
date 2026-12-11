class DeletedMessageEvent {
  const DeletedMessageEvent({
    required this.messageId,
    required this.conversationId,
    required this.deletedAt,
    this.userId,
  });

  final String messageId;
  final String conversationId;
  final DateTime deletedAt;
  final String? userId;

  factory DeletedMessageEvent.fromJson(Map<String, dynamic> json) {
    return DeletedMessageEvent(
      messageId:
          json['messageId']?.toString() ?? json['message_id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ??
          json['conversation_id']?.toString() ??
          '',
      deletedAt: DateTime.parse(
        json['deletedAt']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      userId: json['userId']?.toString() ??
          json['chatUserId']?.toString() ??
          json['user_id']?.toString(),
    );
  }
}
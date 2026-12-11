class DeliveredReceipt {
  const DeliveredReceipt({
    required this.id,
    required this.messageId,
    required this.userId,
    required this.deliveredAt,
    this.conversationId,
  });

  final String id;
  final String messageId;
  final String userId;
  final DateTime deliveredAt;
  final String? conversationId;

  factory DeliveredReceipt.fromJson(Map<String, dynamic> json) {
    return DeliveredReceipt(
      id: json['id']?.toString() ?? '',
      messageId:
          json['messageId']?.toString() ?? json['message_id']?.toString() ?? '',
      userId: json['userId']?.toString() ??
          json['chatUserId']?.toString() ??
          json['user_id']?.toString() ??
          '',
      deliveredAt: DateTime.parse(
        json['deliveredAt']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      conversationId: json['conversationId']?.toString() ??
          json['conversation_id']?.toString(),
    );
  }
}
class RemovedReactionEvent {
  const RemovedReactionEvent({
    required this.messageId,
    required this.conversationId,
    required this.userId,
  });

  final String messageId;
  final String conversationId;
  final String userId;

  factory RemovedReactionEvent.fromJson(Map<String, dynamic> json) {
    return RemovedReactionEvent(
      messageId: json['messageId']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
    );
  }
}
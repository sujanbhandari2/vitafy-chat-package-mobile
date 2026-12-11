class UnreadCountUpdatedEvent {
  const UnreadCountUpdatedEvent({
    required this.conversationId,
    required this.userId,
    required this.unread,
  });

  final String conversationId;
  final String userId;
  final int unread;

  factory UnreadCountUpdatedEvent.fromJson(Map<String, dynamic> json) {
    int parseInt(Object? raw) {
      if (raw is int) {
        return raw;
      }
      if (raw is num) {
        return raw.toInt();
      }
      return int.tryParse(raw?.toString() ?? '') ?? 0;
    }

    return UnreadCountUpdatedEvent(
      conversationId: json['conversationId']?.toString() ??
          json['conversation_id']?.toString() ??
          '',
      userId: json['userId']?.toString() ??
          json['chatUserId']?.toString() ??
          json['user_id']?.toString() ??
          '',
      unread: parseInt(json['unread']),
    );
  }
}
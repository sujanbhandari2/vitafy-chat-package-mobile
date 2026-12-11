class ChatPresenceEvent {
  const ChatPresenceEvent({
    required this.userId,
    required this.tenantId,
    this.name,
  });

  final String userId;
  final String tenantId;
  final String? name;

  factory ChatPresenceEvent.fromJson(Map<String, dynamic> json) {
    return ChatPresenceEvent(
      userId: json['userId']?.toString() ?? '',
      tenantId: json['tenantId']?.toString() ?? '',
      name: json['name']?.toString(),
    );
  }
}
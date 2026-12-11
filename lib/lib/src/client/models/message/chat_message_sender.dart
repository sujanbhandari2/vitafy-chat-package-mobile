class ChatMessageSender {
  const ChatMessageSender({
    required this.id,
    required this.name,
  });

  final String id;
  final String? name;

  factory ChatMessageSender.fromJson(Map<String, dynamic> json) {
    return ChatMessageSender(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString(),
    );
  }
}
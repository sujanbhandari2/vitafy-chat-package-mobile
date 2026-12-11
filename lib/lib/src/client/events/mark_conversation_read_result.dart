class MarkConversationReadResult {
  const MarkConversationReadResult({
    required this.readCount,
    required this.unread,
  });

  final int readCount;
  final int unread;

  factory MarkConversationReadResult.fromJson(Map<String, dynamic> json) {
    int parseInt(Object? raw) {
      if (raw is int) {
        return raw;
      }
      if (raw is num) {
        return raw.toInt();
      }
      return int.tryParse(raw?.toString() ?? '') ?? 0;
    }

    return MarkConversationReadResult(
      readCount: parseInt(json['readCount']),
      unread: parseInt(json['unread']),
    );
  }
}
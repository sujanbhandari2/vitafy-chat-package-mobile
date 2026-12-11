class UserBadgeUpdatedEvent {
  const UserBadgeUpdatedEvent({
    required this.usersWithUnreadMessages,
    this.userId,
    this.totalMessagesSent,
    this.totalUnreadMessages,
    this.conversationsWithUnreadMessages,
  });

  final int usersWithUnreadMessages;
  final String? userId;
  final int? totalMessagesSent;
  final int? totalUnreadMessages;
  final int? conversationsWithUnreadMessages;

  factory UserBadgeUpdatedEvent.fromJson(Map<String, dynamic> json) {
    int parseInt(Object? raw) {
      if (raw is int) {
        return raw;
      }
      if (raw is num) {
        return raw.toInt();
      }
      return int.tryParse(raw?.toString() ?? '') ?? 0;
    }

    int? parseNullableInt(Object? raw) {
      if (raw == null) {
        return null;
      }
      if (raw is int) {
        return raw;
      }
      if (raw is num) {
        return raw.toInt();
      }
      return int.tryParse(raw.toString());
    }

    return UserBadgeUpdatedEvent(
      usersWithUnreadMessages: parseInt(json['usersWithUnreadMessages']),
      userId: json['userId']?.toString(),
      totalMessagesSent: parseNullableInt(json['totalMessagesSent']),
      totalUnreadMessages: parseNullableInt(json['totalUnreadMessages']),
      conversationsWithUnreadMessages:
          parseNullableInt(json['conversationsWithUnreadMessages']),
    );
  }
}
int? chatIntFromJson(dynamic raw) {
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

/// Prisma JSONB / Nest payloads often send `attachments`/`reactions` as `{}`
/// instead of `[]` — never cast those fields with `as List`.
List<dynamic> chatAsDynamicList(dynamic raw) {
  if (raw == null) {
    return const <dynamic>[];
  }
  if (raw is List) {
    return raw;
  }
  if (raw is Map) {
    // Empty `{}` means "no items" (Prisma JSONB default), not one blank object.
    if (raw.isEmpty) {
      return const <dynamic>[];
    }
    // Single attachment object → one-item list.
    return <dynamic>[raw];
  }
  return const <dynamic>[];
}

String chatStringContentFromJson(dynamic raw) {
  if (raw == null) {
    return '';
  }
  if (raw is String) {
    return raw;
  }
  if (raw is Map) {
    final map = Map<String, dynamic>.from(raw);
    for (final key in const ['text', 'body', 'caption', 'content', 'message']) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value;
      }
    }
  }
  return raw.toString();
}

String? chatDeliveryStatusFromJson(Map<String, dynamic> json) {
  final explicit = json['deliveryStatus'] ?? json['delivery_status'];
  if (explicit != null) {
    final s = explicit.toString().trim();
    if (s.isNotEmpty) {
      return s;
    }
  }
  // Do not map generic `status` (e.g. Vitafy REST uses READ for message lifecycle).
  return null;
}

String chatSenderIdFromJson(Map<String, dynamic> json) {
  final rawSender = json['sender'];
  final senderMap =
      rawSender is Map ? Map<String, dynamic>.from(rawSender) : null;
  for (final value in [
    json['senderId'],
    json['sender_id'],
    json['chatUserId'],
    json['chat_user_id'],
    senderMap?['id'],
  ]) {
    if (value == null) {
      continue;
    }
    final trimmed = value.toString().trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
  }
  return '';
}

String? chatTrimToNull(Object? raw) {
  if (raw == null) return null;
  final s = raw.toString().trim();
  return s.isEmpty ? null : s;
}

String? chatFirstNonEmpty(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final raw = json[key];
    if (raw == null) {
      continue;
    }
    final s = raw.toString().trim();
    if (s.isNotEmpty) {
      return s;
    }
  }
  return null;
}
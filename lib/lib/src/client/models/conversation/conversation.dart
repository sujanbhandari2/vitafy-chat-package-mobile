import '../chat_message.dart';
import '../internal/json_helpers.dart';
import 'conversation_message_status.dart';
import 'conversation_participant.dart';
import 'latest_reaction.dart';

ChatMessage? _latestMessageFromJson(Map<String, dynamic> json) {
  final raw = json['latestMessage'] ?? json['latest_message'];
  if (raw is! Map) {
    return null;
  }
  return ChatMessage.fromJson(Map<String, dynamic>.from(raw));
}

LatestReaction? _latestReactionFromJson(Map<String, dynamic> json) {
  final raw = json['latestReaction'] ?? json['latest_reaction'];
  if (raw is! Map) {
    return null;
  }
  final map = Map<String, dynamic>.from(raw);
  final userMap =
      map['user'] is Map ? Map<String, dynamic>.from(map['user'] as Map) : null;
  final id = chatTrimToNull(map['id']);
  final messageId = chatTrimToNull(map['messageId'] ?? map['message_id']);
  final chatUserId = chatTrimToNull(map['chatUserId'] ??
      map['chat_user_id'] ??
      map['userId'] ??
      map['user_id'] ??
      userMap?['id']);
  final createdAt = DateTime.tryParse(
    chatTrimToNull(map['createdAt'] ?? map['created_at']) ?? '',
  );
  if (id == null ||
      messageId == null ||
      chatUserId == null ||
      createdAt == null) {
    return null;
  }
  return LatestReaction.fromJson(map);
}

class Conversation {
  const Conversation({
    required this.id,
    required this.tenantId,
    required this.type,
    required this.title,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    required this.participants,
    this.unreadCount,
    this.latestMessage,
    this.latestMessageId,
    this.latestReaction,
    this.messageState,
    this.messageStatusByUserId = const <String, ConversationMessageStatus>{},
  });

  final String id;
  final String tenantId;
  final String type;
  final String? title;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ConversationParticipant> participants;

  /// Per-user unread from REST list, if the API provides it.
  final int? unreadCount;

  /// Last message on the conversation from REST list payloads (e.g. getConversations).
  final ChatMessage? latestMessage;

  /// Latest message id on the conversation. Falls back to [latestMessage]?.id
  /// when the server only ships the embedded message.
  final String? latestMessageId;

  /// Most recent reaction on the conversation from REST list payloads.
  final LatestReaction? latestReaction;

  /// Current user's read/delivery pointers from REST list `messageState`.
  final ConversationMessageStatus? messageState;

  /// Per-user read/delivery pointers, keyed by user id.
  ///
  /// Sourced from any of these JSON shapes (first non-empty wins):
  ///   - top-level `messageStatus` / `messageStatuses` / `userStatuses` array
  ///   - per-participant `messageStatus` object on `participants[]`
  final Map<String, ConversationMessageStatus> messageStatusByUserId;

  bool get isGlobal => type.toUpperCase() == 'SUPPORT';

  String? _effectiveLatestMessageId() {
    final fromField = latestMessageId?.trim();
    if (fromField != null && fromField.isNotEmpty) {
      return fromField;
    }
    final fromMessage = latestMessage?.id.trim();
    if (fromMessage != null && fromMessage.isNotEmpty) {
      return fromMessage;
    }
    return null;
  }

  /// True when [userId] has at least one unread inbound message.
  ///
  /// Uses REST `messageState` / `messageStatus` cursors vs `latestMessage` id.
  /// Returns `false` when the latest row is your own send, or when read and
  /// delivery cursors are tied to the same id at/ past latest (outbound / caught up).
  bool isUnreadFor(String userId) {
    final me = userId.trim();
    if (me.isEmpty) {
      return false;
    }

    final latest = latestMessage;
    if (latest != null && latest.senderId.trim() == me) {
      return false;
    }

    final latestIdStr = _effectiveLatestMessageId();
    final latestId = int.tryParse(latestIdStr ?? '');
    if (latestId == null) {
      return false;
    }

    final status = messageStatusByUserId[me] ?? messageState;
    final lastReadRaw = status?.lastReadMessageId?.trim();
    final lastDeliveredRaw = status?.lastDeliveredMessageId?.trim();

    if (lastReadRaw != null &&
        lastReadRaw.isNotEmpty &&
        lastDeliveredRaw != null &&
        lastDeliveredRaw.isNotEmpty &&
        lastReadRaw == lastDeliveredRaw) {
      final tiedId = int.tryParse(lastReadRaw);
      if (tiedId != null && tiedId >= latestId) {
        return false;
      }
    }

    if (lastReadRaw == null || lastReadRaw.isEmpty) {
      return true;
    }

    final lastReadId = int.tryParse(lastReadRaw);
    if (lastReadId == null) {
      return true;
    }
    return latestId > lastReadId;
  }

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final rawParticipants =
        json['participants'] as List<dynamic>? ?? <dynamic>[];

    int? parseUnread(Object? raw) {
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

    final participants = rawParticipants
        .map(
          (item) => ConversationParticipant.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();

    final latest = _latestMessageFromJson(json);
    final latestId = chatTrimToNull(json['latestMessageId'] ??
            json['latest_message_id'] ??
            json['lastMessageId'] ??
            json['last_message_id']) ??
        latest?.id.trim();

    return Conversation(
      id: json['id']?.toString() ?? '',
      tenantId: json['tenantId']?.toString() ?? '',
      type: _conversationTypeFromJson(json),
      title: (json['title'] ?? json['name'])?.toString(),
      createdBy: json['createdBy']?.toString(),
      createdAt: DateTime.parse(
        json['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updatedAt']?.toString() ??
            json['createdAt']?.toString() ??
            DateTime.now().toIso8601String(),
      ),
      unreadCount: parseUnread(json['unreadCount'] ?? json['unread']),
      participants: participants,
      latestMessage: latest,
      latestMessageId: (latestId == null || latestId.isEmpty) ? null : latestId,
      latestReaction: _latestReactionFromJson(json),
      messageState: _messageStateFromJson(json),
      messageStatusByUserId: _messageStatusFromJson(json, rawParticipants),
    );
  }
}

ConversationMessageStatus? _messageStateFromJson(Map<String, dynamic> json) {
  final raw = json['messageState'] ?? json['message_state'];
  if (raw is! Map) {
    return null;
  }
  return ConversationMessageStatus.fromJson(
    Map<String, dynamic>.from(raw),
  );
}

Map<String, ConversationMessageStatus> _messageStatusFromJson(
  Map<String, dynamic> json,
  List<dynamic> rawParticipants,
) {
  final out = <String, ConversationMessageStatus>{};

  // Top-level array shapes.
  final topLevel = json['messageStatus'] ??
      json['messageStatuses'] ??
      json['userStatuses'] ??
      json['statuses'];
  if (topLevel is List) {
    for (final item in topLevel) {
      if (item is! Map) continue;
      final status = ConversationMessageStatus.fromJson(
        Map<String, dynamic>.from(item),
      );
      if (status.userId.isEmpty) continue;
      out[status.userId] = status;
    }
  }

  // Per-participant `messageStatus` object fallback.
  for (final raw in rawParticipants) {
    if (raw is! Map) continue;
    final part = Map<String, dynamic>.from(raw);
    final embedded = part['messageStatus'] ??
        part['message_status'] ??
        part['messageState'] ??
        part['message_state'];
    if (embedded is! Map) continue;
    final embeddedMap = Map<String, dynamic>.from(embedded);
    final pid = (part['chatUserId'] ??
            part['userId'] ??
            embeddedMap['userId'] ??
            embeddedMap['chatUserId'] ??
            '')
        .toString()
        .trim();
    if (pid.isEmpty) continue;
    if (out.containsKey(pid)) continue;
    embeddedMap['userId'] = pid;
    out[pid] = ConversationMessageStatus.fromJson(embeddedMap);
  }

  return out;
}

String _conversationTypeFromJson(Map<String, dynamic> json) {
  final raw = json['type'] ??
      json['conversationType'] ??
      json['conversation_type'];
  if (raw != null) {
    final value = raw.toString().trim();
    if (value.isNotEmpty) {
      return value;
    }
  }
  final flagged = json['isGroup'] ?? json['is_group'];
  if (flagged == true || flagged?.toString().toLowerCase() == 'true') {
    return 'GROUP';
  }
  return 'DIRECT';
}
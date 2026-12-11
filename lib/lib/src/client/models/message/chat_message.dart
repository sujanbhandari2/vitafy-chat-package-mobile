import '../internal/json_helpers.dart';
import 'chat_attachment.dart';
import 'chat_message_sender.dart';
import 'delivered_receipt.dart';
import 'message_reaction.dart';
import 'message_type.dart';
import 'read_receipt.dart';
import 'reply_to_message.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.tenantId,
    required this.senderId,
    required this.type,
    required this.content,
    required this.attachments,
    required this.replyToMessageId,
    required this.replyTo,
    required this.translatedMessage,
    required this.transcribedMessage,
    required this.editedAt,
    required this.deletedAt,
    required this.createdAt,
    required this.reactions,
    required this.deliveredReceipts,
    required this.readReceipts,
    this.sender,
    this.deliveryStatus,
    this.deliveredToCount,
    this.readByCount,
  });

  final String id;
  final String conversationId;
  final String tenantId;
  final String senderId;
  final MessageType type;
  final String content;
  final List<ChatAttachment> attachments;
  final String? replyToMessageId;
  final ReplyToMessage? replyTo;
  final String? translatedMessage;
  final String? transcribedMessage;
  final DateTime? editedAt;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final List<MessageReaction> reactions;
  final List<DeliveredReceipt> deliveredReceipts;
  final List<ReadReceipt> readReceipts;
  final ChatMessageSender? sender;

  /// Server-provided delivery/read aggregate when present (e.g. SENT, DELIVERED, SEEN).
  final String? deliveryStatus;

  /// Other participants with a delivery cursor at or past this message (REST aggregate).
  final int? deliveredToCount;

  /// Other participants with a read cursor at or past this message (REST aggregate).
  final int? readByCount;

  bool get isDeleted => deletedAt != null;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawReactions = chatAsDynamicList(json['reactions']);
    final rawDelivered = chatAsDynamicList(
      json['deliveredReceipts'] ?? json['delivered_receipts'],
    );
    final rawReceipts = chatAsDynamicList(
      json['readReceipts'] ?? json['read_receipts'],
    );
    final rawAttachments = chatAsDynamicList(json['attachments']);
    final rawType =
        json['type']?.toString() ?? json['messageType']?.toString() ?? 'TEXT';

    return ChatMessage(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ??
          json['conversation_id']?.toString() ??
          '',
      tenantId:
          json['tenantId']?.toString() ?? json['tenant_id']?.toString() ?? '',
      senderId: chatSenderIdFromJson(json),
      type: parseMessageType(rawType),
      content: chatStringContentFromJson(json['content']),
      attachments: rawAttachments
          .whereType<Map>()
          .map(
            (item) => ChatAttachment.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
      replyToMessageId: json['replyToMessageId']?.toString(),
      replyTo: json['replyTo'] is Map
          ? ReplyToMessage.fromJson(
              Map<String, dynamic>.from(json['replyTo'] as Map),
            )
          : null,
      translatedMessage: json['translatedMessage']?.toString(),
      transcribedMessage: json['transcribedMessage']?.toString(),
      editedAt: json['editedAt'] == null && json['edited_at'] == null
          ? null
          : DateTime.parse(
              json['editedAt']?.toString() ??
                  json['edited_at']?.toString() ??
                  DateTime.now().toIso8601String(),
            ),
      deletedAt: json['deletedAt'] == null
          ? null
          : DateTime.parse(json['deletedAt'].toString()),
      createdAt: DateTime.parse(
        json['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      reactions: rawReactions
          .whereType<Map>()
          .map(
            (item) => MessageReaction.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
      deliveredReceipts: rawDelivered
          .whereType<Map>()
          .map(
            (item) => DeliveredReceipt.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
      readReceipts: rawReceipts
          .whereType<Map>()
          .map(
            (item) =>
                ReadReceipt.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
      sender: json['sender'] is Map
          ? ChatMessageSender.fromJson(
              Map<String, dynamic>.from(json['sender'] as Map),
            )
          : null,
      deliveryStatus: chatDeliveryStatusFromJson(json),
      deliveredToCount: chatIntFromJson(
        json['deliveredToCount'] ?? json['delivered_to_count'],
      ),
      readByCount: chatIntFromJson(json['readByCount'] ?? json['read_by_count']),
    );
  }

  ChatMessage copyWith({
    String? content,
    List<ChatAttachment>? attachments,
    String? replyToMessageId,
    ReplyToMessage? replyTo,
    String? translatedMessage,
    String? transcribedMessage,
    DateTime? editedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    List<MessageReaction>? reactions,
    List<DeliveredReceipt>? deliveredReceipts,
    List<ReadReceipt>? readReceipts,
    String? deliveryStatus,
    int? deliveredToCount,
    int? readByCount,
  }) {
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      tenantId: tenantId,
      senderId: senderId,
      type: type,
      content: content ?? this.content,
      attachments: attachments ?? this.attachments,
      replyToMessageId: replyToMessageId ?? this.replyToMessageId,
      replyTo: replyTo ?? this.replyTo,
      translatedMessage: translatedMessage ?? this.translatedMessage,
      transcribedMessage: transcribedMessage ?? this.transcribedMessage,
      editedAt: editedAt ?? this.editedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      createdAt: createdAt,
      reactions: reactions ?? this.reactions,
      deliveredReceipts: deliveredReceipts ?? this.deliveredReceipts,
      readReceipts: readReceipts ?? this.readReceipts,
      sender: sender,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      deliveredToCount: deliveredToCount ?? this.deliveredToCount,
      readByCount: readByCount ?? this.readByCount,
    );
  }
}
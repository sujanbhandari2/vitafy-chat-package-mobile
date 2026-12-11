import '../../client/inbox/delivery_status.dart';
import '../../client/models/chat_message.dart';
import '../../models/messenger_message.dart';
import '../../models/messenger_message_attachment.dart';
import '../../utils/messenger_media_url.dart';
import '../messenger_media_send_orchestrator.dart';

/// Pure mapping helpers extracted from [MessengerChatShell] state.
class ShellMessageMapper {
  const ShellMessageMapper({
    required this.currentUserId,
    required this.currentUserName,
    this.mediaBaseOrigin,
  });

  final String currentUserId;
  final String currentUserName;
  final String? mediaBaseOrigin;

  String tempMessageId(MessengerMediaKind kind) {
    return 'pending-${kind.name}-${DateTime.now().microsecondsSinceEpoch}';
  }

  List<MessengerMessageAttachment> uiAttachmentsFromChatMessage(
    ChatMessage message,
  ) {
    return messengerAttachmentsFromChatMessage(
      message,
      fallbackType: toUiType(message.type),
      mediaBaseOrigin: mediaBaseOrigin,
    );
  }

  MessengerChatMessage toUiMessage(ChatMessage message) {
    final body = message.content.trim();
    final deliveryStatus = message.senderId == currentUserId
        ? messengerDeliveryStatusFor(
            message,
            currentUserId: currentUserId,
          )
        : MessengerDeliveryStatus.none;
    final uiAttachments = uiAttachmentsFromChatMessage(message);
    final transcribed = message.transcribedMessage?.trim();
    final transcribedMessage =
        transcribed != null && transcribed.isNotEmpty ? transcribed : null;
    if (uiAttachments.isEmpty) {
      return MessengerChatMessage(
        id: message.id,
        senderId: message.senderId,
        senderLabel: message.senderId == currentUserId
            ? currentUserName
            : (message.sender?.name ?? message.senderId),
        type: toUiType(message.type),
        content: body,
        createdAt: message.createdAt,
        deliveryStatus: deliveryStatus,
        quotedReply: shellQuotedReply(message),
        transcribedMessage: transcribedMessage,
      );
    }
    final primary = uiAttachments.first;
    final primaryUrl = messengerAbsoluteMediaUrl(
      primary.url,
      baseOrigin: mediaBaseOrigin,
    );
    return MessengerChatMessage(
      id: message.id,
      senderId: message.senderId,
      senderLabel: message.senderId == currentUserId
          ? currentUserName
          : (message.sender?.name ?? message.senderId),
      type: toUiType(message.type),
      content: primaryUrl.isNotEmpty
          ? primaryUrl
          : messengerAbsoluteMediaUrl(body, baseOrigin: mediaBaseOrigin),
      caption: body.isNotEmpty ? body : null,
      attachments: uiAttachments,
      createdAt: message.createdAt,
      deliveryStatus: deliveryStatus,
      quotedReply: shellQuotedReply(message),
      transcribedMessage: transcribedMessage,
    );
  }

  MessengerQuotedMessage? shellQuotedReply(ChatMessage message) {
    final r = message.replyTo;
    if (r == null) {
      return null;
    }
    final id = r.id.trim();
    if (id.isEmpty) {
      return null;
    }
    final label = r.sender?.name?.trim();
    return MessengerQuotedMessage(
      messageId: id,
      senderLabel: label != null && label.isNotEmpty ? label : r.senderId,
      preview: shellReplyToPreview(r),
      messageType: toUiType(r.type),
    );
  }

  String shellReplyToPreview(ReplyToMessage r) {
    final c = r.content.trim();
    if (c.isNotEmpty) {
      return c.length > 80 ? '${c.substring(0, 79)}…' : c;
    }
    switch (r.type) {
      case MessageType.image:
        return 'Photo';
      case MessageType.video:
        return 'Video';
      case MessageType.voice:
        return 'Voice message';
      case MessageType.file:
        return 'File';
      case MessageType.text:
      case MessageType.link:
      case MessageType.other:
        return 'Message';
    }
  }

  static MessengerMessageType toUiType(MessageType type) {
    switch (type) {
      case MessageType.image:
        return MessengerMessageType.image;
      case MessageType.voice:
        return MessengerMessageType.voice;
      case MessageType.video:
        return MessengerMessageType.video;
      case MessageType.file:
        return MessengerMessageType.file;
      case MessageType.text:
      case MessageType.link:
      case MessageType.other:
        return MessengerMessageType.text;
    }
  }

  static MessageType toBackendType(MessengerMessageType type) {
    switch (type) {
      case MessengerMessageType.image:
        return MessageType.image;
      case MessengerMessageType.voice:
        return MessageType.voice;
      case MessengerMessageType.video:
        return MessageType.video;
      case MessengerMessageType.file:
        return MessageType.file;
      case MessengerMessageType.text:
        return MessageType.text;
    }
  }

  static String fileNameFromPath(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) {
      return 'attachment';
    }
    final normalized = trimmed.replaceAll('\\', '/');
    final segments = normalized.split('/');
    return segments.isEmpty || segments.last.trim().isEmpty
        ? 'attachment'
        : segments.last.trim();
  }

  static MessengerMediaKind mediaKindForMessageType(MessageType type) {
    switch (type) {
      case MessageType.image:
        return MessengerMediaKind.image;
      case MessageType.voice:
        return MessengerMediaKind.voice;
      case MessageType.video:
        return MessengerMediaKind.video;
      case MessageType.file:
      case MessageType.text:
      case MessageType.link:
      case MessageType.other:
        return MessengerMediaKind.file;
    }
  }
}

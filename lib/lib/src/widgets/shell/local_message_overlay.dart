import '../../models/messenger_message.dart';

/// Optimistic / in-flight local messages merged over host-provided messages.
class LocalMessageOverlay {
  final Map<String, List<MessengerChatMessage>> _byConversation =
      <String, List<MessengerChatMessage>>{};

  Map<String, List<MessengerChatMessage>> get byConversation => _byConversation;

  /// Pure merge used by the shell when rendering a conversation thread.
  static List<MessengerChatMessage> merge({
    required List<MessengerChatMessage> hostMessages,
    required List<MessengerChatMessage> localMessages,
    required String? conversationId,
  }) {
    if (conversationId == null) {
      return hostMessages;
    }
    if (localMessages.isEmpty) {
      return hostMessages;
    }
    final localById = <String, MessengerChatMessage>{
      for (final item in localMessages) item.id: item,
    };
    final merged = <MessengerChatMessage>[];
    final seen = <String>{};
    for (final hostMsg in hostMessages) {
      final localMsg = localById[hostMsg.id];
      // Prefer local when the host echo is missing attachment URLs (common right
      // after media send before REST refetch).
      if (localMsg != null &&
          localMsg.attachments.isNotEmpty &&
          hostMsg.attachments.isEmpty) {
        merged.add(localMsg);
      } else {
        merged.add(hostMsg);
      }
      seen.add(hostMsg.id);
    }
    for (final localMsg in localMessages) {
      if (!seen.contains(localMsg.id)) {
        merged.add(localMsg);
      }
    }
    merged.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return merged;
  }

  List<MessengerChatMessage> messagesForConversation(
    String? conversationId,
    List<MessengerChatMessage> hostMessages,
  ) {
    if (conversationId == null) {
      return hostMessages;
    }
    final key = conversationId.trim();
    final local = _byConversation[key] ?? const [];
    return merge(
      hostMessages: hostMessages,
      localMessages: local,
      conversationId: conversationId,
    );
  }

  void upsert(String conversationId, MessengerChatMessage message) {
    final list = List<MessengerChatMessage>.from(
      _byConversation[conversationId] ?? const [],
    );
    final index = list.indexWhere((item) => item.id == message.id);
    if (index == -1) {
      list.add(message);
    } else {
      list[index] = message;
    }
    _byConversation[conversationId] = list;
  }

  void remove(String conversationId, String messageId) {
    final current = _byConversation[conversationId];
    if (current == null || current.isEmpty) {
      return;
    }
    final next = current.where((item) => item.id != messageId).toList();
    if (next.isEmpty) {
      _byConversation.remove(conversationId);
    } else {
      _byConversation[conversationId] = next;
    }
  }

  void updateUploadProgress(
    String conversationId,
    String messageId,
    double progress,
  ) {
    final current = _byConversation[conversationId];
    if (current == null || current.isEmpty) {
      return;
    }
    _byConversation[conversationId] = current
        .map(
          (item) => item.id == messageId
              ? MessengerChatMessage(
                  id: item.id,
                  senderId: item.senderId,
                  senderLabel: item.senderLabel,
                  type: item.type,
                  content: item.content,
                  caption: item.caption,
                  attachments: item.attachments,
                  createdAt: item.createdAt,
                  isDeleted: item.isDeleted,
                  deliveryStatus: item.deliveryStatus,
                  reactions: item.reactions,
                  isUploading: true,
                  isUploadFailed: false,
                  uploadProgress: progress,
                  senderAvatarUrl: item.senderAvatarUrl,
                  quotedReply: item.quotedReply,
                  transcribedMessage: item.transcribedMessage,
                )
              : item,
        )
        .toList();
  }

  void updateUploadFailure(String conversationId, String messageId) {
    final current = _byConversation[conversationId];
    if (current == null || current.isEmpty) {
      return;
    }
    _byConversation[conversationId] = current
        .map(
          (item) => item.id == messageId
              ? MessengerChatMessage(
                  id: item.id,
                  senderId: item.senderId,
                  senderLabel: item.senderLabel,
                  type: item.type,
                  content: item.content,
                  caption: item.caption,
                  attachments: item.attachments,
                  createdAt: item.createdAt,
                  isDeleted: item.isDeleted,
                  deliveryStatus: item.deliveryStatus,
                  reactions: item.reactions,
                  isUploading: false,
                  isUploadFailed: true,
                  uploadProgress: null,
                  senderAvatarUrl: item.senderAvatarUrl,
                  quotedReply: item.quotedReply,
                  transcribedMessage: item.transcribedMessage,
                )
              : item,
        )
        .toList();
  }
}

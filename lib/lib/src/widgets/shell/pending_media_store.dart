import '../messenger_media_send_orchestrator.dart';

/// Pending composer attachments keyed by conversation id.
class PendingMediaStore {
  final Map<String, List<MessengerPickedMedia>> _pendingByConversation =
      <String, List<MessengerPickedMedia>>{};
  final Set<String> sendingConversationIds = <String>{};

  static String? conversationKey(String? conversationId) {
    final trimmed = conversationId?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  List<MessengerPickedMedia> pendingForKey(String? conversationId) {
    final key = conversationKey(conversationId);
    if (key == null) {
      return const [];
    }
    return List<MessengerPickedMedia>.from(
      _pendingByConversation[key] ?? const [],
    );
  }

  void append(String conversationId, List<MessengerPickedMedia> items) {
    if (items.isEmpty) {
      return;
    }
    final current = List<MessengerPickedMedia>.from(
      _pendingByConversation[conversationId] ?? const [],
    );
    current.addAll(items);
    _pendingByConversation[conversationId] = current;
  }

  void removeAt(String conversationId, int index) {
    final current = List<MessengerPickedMedia>.from(
      _pendingByConversation[conversationId] ?? const [],
    );
    if (index < 0 || index >= current.length) {
      return;
    }
    current.removeAt(index);
    if (current.isEmpty) {
      _pendingByConversation.remove(conversationId);
    } else {
      _pendingByConversation[conversationId] = current;
    }
  }

  void replaceAt(
    String conversationId,
    int index,
    MessengerPickedMedia media,
  ) {
    final current = List<MessengerPickedMedia>.from(
      _pendingByConversation[conversationId] ?? const [],
    );
    if (index < 0 || index >= current.length) {
      return;
    }
    current[index] = media;
    _pendingByConversation[conversationId] = current;
  }

  void clear(String conversationId) {
    _pendingByConversation.remove(conversationId);
  }

  void setAll(String conversationId, List<MessengerPickedMedia> items) {
    if (items.isEmpty) {
      _pendingByConversation.remove(conversationId);
    } else {
      _pendingByConversation[conversationId] =
          List<MessengerPickedMedia>.from(items);
    }
  }

  bool isSending(String conversationId) =>
      sendingConversationIds.contains(conversationId);

  void markSending(String conversationId, {required bool sending}) {
    if (sending) {
      sendingConversationIds.add(conversationId);
    } else {
      sendingConversationIds.remove(conversationId);
    }
  }
}

/// Avoid treating every row as "opening" when both ids are empty (`'' == ''`).
bool isDirectOpenBusyForUser(String openingDirectUserId, String userId) {
  final open = openingDirectUserId.trim();
  return open.isNotEmpty && open == userId.trim();
}

/// Avoid treating every row as "opening" when both ids are empty (`'' == ''`).
bool isConversationOpenBusy(
  String openingConversationId,
  String? conversationId,
) {
  final open = openingConversationId.trim();
  final id = conversationId?.trim() ?? '';
  return open.isNotEmpty && id.isNotEmpty && open == id;
}
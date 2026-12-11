import 'dart:io';

import 'package:dio/dio.dart';

import 'chat_auth.dart';
import 'events/chat_messages_page.dart';
import 'events/chat_socket_event.dart';
import 'events/chat_tenant_scope.dart';
import 'events/mark_conversation_read_result.dart';
import 'models/chat_message.dart';
import 'models/chat_user_registration_payload.dart';
import 'models/conversation.dart';
import 'models/tenant_user.dart';

export 'events/chat_messages_page.dart';
export 'events/chat_presence_event.dart';
export 'events/chat_socket_event.dart';
export 'events/chat_tenant_scope.dart';
export 'events/chat_typing_event.dart';
export 'events/conversation_created_event.dart';
export 'events/conversation_message_event.dart';
export 'events/mark_conversation_read_result.dart';
export 'events/message_edited_event.dart';
export 'events/removed_reaction_event.dart';
export 'events/unread_count_updated_event.dart';
export 'events/user_badge_updated_event.dart';

abstract class ChatRepository {
  Future<void> connectSocket(ChatAuth auth);
  void disconnectSocket();

  /// Best-effort client → server presence hint before the socket goes away.
  ///
  /// The server is expected to handle it alongside disconnect; presence is
  /// ultimately authoritative via server socket ref-count / heartbeats.
  void emitGoingOffline({
    required String userId,
    required String reason,
  });

  Stream<ChatSocketEvent> get socketEvents;

  Future<ChatTenantScope> getTenantScope(ChatAuth auth);
  Future<TenantUser> registerOrGetUser(
    ChatAuth auth, {
    String? externalTenantId,
    String? externalUserId,
    String? providerId,
    String? providerUserId,
    String? externalUserRole,
    String? email,
    String? name,
    String? profile,
  });

  /// Batch merge users + create DIRECT (two users, no [groupName]) or GROUP
  /// (non-empty [groupName], including two-user groups).
  Future<Conversation> startConversation(
    ChatAuth auth, {
    required List<ChatUserRegistrationBody> users,
    String? groupName,
  });
  Future<List<Conversation>> getConversations(
    ChatAuth auth, {
    String? forUserId,
  });
  Future<List<TenantUser>> getUsers(
    ChatAuth auth, {
    int? limit,
    int? page,
    int? pageSize,
  });
  Future<ChatMessagesPage> getMessages(
    ChatAuth auth,
    String conversationId, {
    int page,
    int pageSize,
  });

  Future<Conversation> createConversation(
    ChatAuth auth, {
    String type,
    String? title,
    String? creatorUserId,
    List<String>? participantIds,
  });
  Future<Conversation> updateConversation(
    ChatAuth auth, {
    required String conversationId,
    String? title,
    String? actorUserId,
  });
  Future<ConversationParticipant> addParticipant(
    ChatAuth auth, {
    required String conversationId,
    required String userId,
    String? actorUserId,
  });
  Future<void> removeParticipant(
    ChatAuth auth, {
    required String conversationId,
    required String userId,
    String? actorUserId,
  });
  Future<List<ChatAttachment>> uploadFiles(
    ChatAuth auth,
    List<File> files, {
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  });
  Future<ChatMessage> sendRestMessage(
    ChatAuth auth, {
    required String conversationId,
    required String senderId,
    required MessageType type,
    String content,
    List<ChatAttachment> attachments,
    String? replyToMessageId,
  });

  Future<void> joinConversation(String conversationId);
  Future<void> leaveConversation(String conversationId);
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required MessageType type,
    required String content,
    String? replyToMessageId,
  });
  Future<void> startTyping(String conversationId);
  Future<void> stopTyping(String conversationId);
  Future<MessageReaction> reactToMessage({
    required String conversationId,
    required String messageId,
    required String reactionType,
  });
  Future<bool> removeReaction({
    required String conversationId,
    required String messageId,
  });
  Future<DeliveredReceipt> markAsDelivered({
    required String conversationId,
    required String messageId,
  });
  Future<ReadReceipt> markAsRead({
    required String conversationId,
    required String messageId,
  });
  Future<MarkConversationReadResult> markConversationRead({
    required String conversationId,
  });
  Future<DeleteMessageResult> deleteMessage(
    ChatAuth auth, {
    required String conversationId,
    required String messageId,
    required String userId,
  });
  Future<ChatMessage> transcribeMessage(
    ChatAuth auth, {
    required String conversationId,
    required String messageId,
  });
  Future<void> deleteConversation(
    ChatAuth auth, {
    required String conversationId,
    String? actorUserId,
  });
  Future<ChatMessage> editMessage({
    required String conversationId,
    required String messageId,
    required String content,
  });

  Future<DeliveredReceipt> markAsDeliveredRest(
    ChatAuth auth, {
    required String conversationId,
    required String messageId,
  });

  Future<ReadReceipt> markAsReadRest(
    ChatAuth auth, {
    required String conversationId,
    required String messageId,
  });
}

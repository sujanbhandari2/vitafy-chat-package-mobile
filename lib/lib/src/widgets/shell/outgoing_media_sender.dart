import 'dart:io';

import 'package:flutter/material.dart';

import '../../client/chat_auth.dart';
import '../../client/chat_client.dart';
import '../../client/models/chat_message.dart';
import '../../models/messenger_message.dart';
import '../../models/messenger_message_attachment.dart';
import '../../utils/messenger_composer_attachments.dart';
import '../messenger_media_send_orchestrator.dart';
import 'local_message_overlay.dart';
import 'media_orchestrator_cache.dart';
import 'pending_media_store.dart';
import 'shell_message_mapper.dart';

/// Host-provided callbacks and config for [OutgoingMediaSender].
class OutgoingMediaSenderHost {
  const OutgoingMediaSenderHost({
    required this.enablePackageMediaSending,
    required this.mediaChatClient,
    required this.mediaChatAuth,
    required this.mediaSenderId,
    required this.mediaPicker,
    required this.mediaRecorder,
    required this.currentUserId,
    required this.currentUserName,
    required this.selectedConversationId,
    required this.composerController,
    required this.composerReplyDraft,
    required this.prepareOutgoingConversation,
    required this.onSend,
    required this.onPreparePickedMedia,
    required this.onMediaSendStart,
    required this.onMediaSendProgress,
    required this.onMediaSendError,
    required this.onMediaMessageSent,
    required this.onMediaMessageSentForConversation,
    required this.onComposerReplyDraftChanged,
    required this.mediaBaseOrigin,
  });

  final bool enablePackageMediaSending;
  final ChatClient? mediaChatClient;
  final ChatAuth? mediaChatAuth;
  final String? mediaSenderId;
  final MessengerMediaPicker? mediaPicker;
  final MessengerAudioRecorder? mediaRecorder;
  final String currentUserId;
  final String currentUserName;
  final String? selectedConversationId;
  final TextEditingController composerController;
  final MessengerComposerReplyDraft? composerReplyDraft;
  final Future<String?> Function(String conversationId)? prepareOutgoingConversation;
  final VoidCallback onSend;
  final Future<List<MessengerPickedMedia>> Function(
    BuildContext context,
    MessengerMediaKind kind,
    List<MessengerPickedMedia> picked,
  )? onPreparePickedMedia;
  final void Function(MessengerChatMessage message)? onMediaSendStart;
  final void Function(String sessionId, double progress)? onMediaSendProgress;
  final void Function(String phase, Object error)? onMediaSendError;
  final void Function(MessengerChatMessage message)? onMediaMessageSent;
  final void Function(String conversationId, ChatMessage message)?
      onMediaMessageSentForConversation;
  final void Function(MessengerComposerReplyDraft? draft)?
      onComposerReplyDraftChanged;
  final String? mediaBaseOrigin;
}

/// Outgoing media pick/send/retry flow (extracted from [MessengerChatShell]).
class OutgoingMediaSender {
  OutgoingMediaSender({
    required this.pendingStore,
    required this.localOverlay,
    required this.orchestratorCache,
    required this.onChanged,
    required this.isMounted,
  });

  final PendingMediaStore pendingStore;
  final LocalMessageOverlay localOverlay;
  final MediaOrchestratorCache orchestratorCache;
  final VoidCallback onChanged;
  final bool Function() isMounted;

  ShellMessageMapper _mapperFor(OutgoingMediaSenderHost host) {
    return ShellMessageMapper(
      currentUserId: host.currentUserId,
      currentUserName: host.currentUserName,
      mediaBaseOrigin: host.mediaBaseOrigin,
    );
  }

  MessengerMediaSendOrchestrator? _resolveOrchestrator(OutgoingMediaSenderHost host) {
    return orchestratorCache.resolve(
      enablePackageMediaSending: host.enablePackageMediaSending,
      client: host.mediaChatClient,
      auth: host.mediaChatAuth,
      senderId: host.mediaSenderId,
      picker: host.mediaPicker,
      recorder: host.mediaRecorder,
    );
  }

  Future<void> handleMediaPick({
    required BuildContext context,
    required OutgoingMediaSenderHost host,
    required MessengerMediaKind kind,
    required VoidCallback fallback,
  }) async {
    final orchestrator = _resolveOrchestrator(host);
    final pickKey = PendingMediaStore.conversationKey(host.selectedConversationId);
    if (orchestrator == null || pickKey == null) {
      fallback();
      return;
    }
    List<MessengerPickedMedia> picked;
    try {
      picked = await orchestrator.pickMediaMany(kind);
    } catch (error) {
      host.onMediaSendError?.call('picker-${kind.name}', error);
      fallback();
      return;
    }
    if (picked.isEmpty) {
      return;
    }
    if (!isMounted()) {
      return;
    }
    final prepare = host.onPreparePickedMedia;
    if (prepare != null) {
      picked = await prepare(context, kind, picked);
      if (picked.isEmpty || !isMounted()) {
        return;
      }
    }
    pendingStore.append(pickKey, picked);
    onChanged();
  }

  Future<void> handleSendPressed({
    required OutgoingMediaSenderHost host,
    String? conversationId,
  }) async {
    final selectionKey = PendingMediaStore.conversationKey(
      conversationId ?? host.selectedConversationId,
    );
    if (selectionKey == null) {
      return;
    }

    var pendingList = pendingStore.pendingForKey(selectionKey);
    var targetConversationId = selectionKey;
    final mapper = _mapperFor(host);

    final prepare = host.prepareOutgoingConversation;
    if (prepare != null) {
      final resolved = await prepare(targetConversationId);
      if (resolved == null || resolved.trim().isEmpty) {
        host.onMediaSendError?.call(
          'conversation',
          StateError(
            'Could not prepare conversation for outgoing message.',
          ),
        );
        return;
      }
      targetConversationId = resolved.trim();
      if (selectionKey != targetConversationId) {
        if (isMounted()) {
          pendingStore.clear(selectionKey);
          if (pendingList.isNotEmpty) {
            pendingStore.setAll(targetConversationId, pendingList);
          }
          onChanged();
        }
        pendingList = pendingStore.pendingForKey(targetConversationId);
      }
    }
    if (pendingStore.isSending(targetConversationId)) {
      return;
    }
    if (pendingList.isEmpty) {
      host.onSend();
      return;
    }

    if (pendingAttachmentsOverLimit(pendingList)) {
      host.onMediaSendError?.call(
        'attachments-limit',
        StateError('Attachments exceed the 25 MB combined limit.'),
      );
      return;
    }

    final orchestrator = _resolveOrchestrator(host);
    if (orchestrator == null) {
      host.onMediaSendError?.call(
        'media-config',
        StateError(
          'Media sending is not configured. '
          'Provide mediaChatClient, mediaChatAuth, and mediaSenderId.',
        ),
      );
      return;
    }

    final caption = host.composerController.text.trim();
    final uploadSessionId =
        'pending-upload-${DateTime.now().microsecondsSinceEpoch}';
    final optimisticAttachments = pendingList
        .map(
          (item) => MessengerMessageAttachment(
            url: item.file.path,
            fileName: item.displayName,
            kind: messengerAttachmentKindFromMimeAndName(
              fileName: item.displayName,
              fallbackType: ShellMessageMapper.toUiType(item.messageType),
            ),
          ),
        )
        .toList(growable: false);
    final optimistic = MessengerChatMessage(
      id: uploadSessionId,
      senderId: host.currentUserId,
      senderLabel: host.currentUserName,
      type: ShellMessageMapper.toUiType(pendingList.first.messageType),
      content: pendingList.first.file.path,
      caption: caption.isEmpty ? null : caption,
      attachments: optimisticAttachments,
      createdAt: DateTime.now(),
      isUploading: true,
      uploadProgress: 0,
    );
    localOverlay.upsert(targetConversationId, optimistic);
    if (isMounted()) {
      onChanged();
    }
    host.onMediaSendStart?.call(optimistic);
    if (isMounted()) {
      pendingStore.markSending(targetConversationId, sending: true);
      onChanged();
    }
    final trimmedReplyId =
        host.composerReplyDraft?.targetMessageId.trim() ?? '';
    final replyToMessageId = trimmedReplyId.isEmpty ? null : trimmedReplyId;

    try {
      final result = await orchestrator.sendPendingAttachments(
        conversationId: targetConversationId,
        pending: pendingList,
        caption: caption,
        replyToMessageId: replyToMessageId,
        onUploadProgress: (sentCount, progress) {
          localOverlay.updateUploadProgress(
            targetConversationId,
            uploadSessionId,
            progress,
          );
          host.onMediaSendProgress?.call(uploadSessionId, progress);
          if (isMounted()) {
            onChanged();
          }
        },
      );
      localOverlay.remove(targetConversationId, uploadSessionId);

      if (result.ok) {
        final sentUiMessages = result.sentMessages
            .map(mapper.toUiMessage)
            .toList(growable: false);
        for (var i = 0; i < result.sentMessages.length; i++) {
          final sent = result.sentMessages[i];
          final sentUi = sentUiMessages[i];
          localOverlay.upsert(targetConversationId, sentUi);
          host.onMediaMessageSent?.call(sentUi);
          host.onMediaMessageSentForConversation?.call(
            targetConversationId,
            sent,
          );
        }
        if (isMounted()) {
          pendingStore.clear(targetConversationId);
          host.composerController.clear();
          host.onComposerReplyDraftChanged?.call(null);
          onChanged();
        }
      } else {
        final remaining = pendingList.sublist(
          result.sentPendingCount.clamp(0, pendingList.length),
        );
        if (result.sentPendingCount == 0) {
          localOverlay.upsert(
            targetConversationId,
            MessengerChatMessage(
              id: optimistic.id,
              senderId: optimistic.senderId,
              senderLabel: optimistic.senderLabel,
              type: optimistic.type,
              content: optimistic.content,
              caption: optimistic.caption,
              attachments: optimistic.attachments,
              createdAt: optimistic.createdAt,
              isDeleted: optimistic.isDeleted,
              deliveryStatus: optimistic.deliveryStatus,
              reactions: optimistic.reactions,
              isUploading: false,
              isUploadFailed: true,
              uploadProgress: null,
              senderAvatarUrl: optimistic.senderAvatarUrl,
              quotedReply: optimistic.quotedReply,
              transcribedMessage: optimistic.transcribedMessage,
            ),
          );
        }
        if (isMounted()) {
          pendingStore.setAll(targetConversationId, remaining);
          for (final sent in result.sentMessages) {
            final partialUi = mapper.toUiMessage(sent);
            localOverlay.upsert(targetConversationId, partialUi);
            host.onMediaMessageSent?.call(partialUi);
            host.onMediaMessageSentForConversation?.call(
              targetConversationId,
              sent,
            );
          }
          onChanged();
        }
        host.onMediaSendError?.call(
          uploadSessionId,
          StateError(result.error ?? 'Send failed'),
        );
      }
    } catch (error) {
      localOverlay.updateUploadFailure(targetConversationId, uploadSessionId);
      host.onMediaSendError?.call(uploadSessionId, error);
      if (isMounted()) {
        onChanged();
      }
    } finally {
      if (isMounted()) {
        pendingStore.markSending(targetConversationId, sending: false);
        onChanged();
      }
    }
  }

  Future<void> retryFailedUpload({
    required OutgoingMediaSenderHost host,
    String? conversationId,
    required String failedMessageId,
  }) async {
    final key = PendingMediaStore.conversationKey(conversationId);
    if (key == null || pendingStore.isSending(key)) {
      return;
    }
    final local = localOverlay.byConversation[key] ?? const [];
    MessengerChatMessage? failed;
    for (final message in local) {
      if (message.id == failedMessageId && message.isUploadFailed) {
        failed = message;
        break;
      }
    }
    if (failed == null) {
      return;
    }

    final existingPending = pendingStore.pendingForKey(key);
    if (existingPending.isEmpty) {
      final rebuiltPending = pendingMediaFromFailedMessage(failed);
      if (rebuiltPending.isNotEmpty) {
        pendingStore.setAll(key, rebuiltPending);
        onChanged();
      }
    }
    localOverlay.remove(key, failedMessageId);
    onChanged();
    await handleSendPressed(host: host, conversationId: key);
  }

  static List<MessengerPickedMedia> pendingMediaFromFailedMessage(
    MessengerChatMessage message,
  ) {
    if (message.attachments.isNotEmpty) {
      return message.attachments
          .map(
            (att) => MessengerPickedMedia(
              file: File(att.url),
              messageType: ShellMessageMapper.toBackendType(message.type),
              displayName: att.fileName ?? ShellMessageMapper.fileNameFromPath(att.url),
            ),
          )
          .toList(growable: false);
    }
    final path = message.content.trim();
    if (path.isEmpty) {
      return const [];
    }
    return [
      MessengerPickedMedia(
        file: File(path),
        messageType: ShellMessageMapper.toBackendType(message.type),
        displayName: ShellMessageMapper.fileNameFromPath(path),
      ),
    ];
  }
}
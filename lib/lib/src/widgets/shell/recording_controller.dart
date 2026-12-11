import 'package:flutter/foundation.dart';

import '../messenger_media_send_orchestrator.dart';
import 'pending_media_store.dart';

/// Package voice recording state and orchestration (no [BuildContext]).
class RecordingController {
  RecordingController({
    required this.pendingStore,
    required this.resolveOrchestrator,
    required this.onChanged,
    required this.isMounted,
    required this.onToggleRecording,
    required this.onMediaSendError,
    required this.showSettingsPrompt,
  });

  static const String microphonePermissionMessage =
      'Microphone access is required to record an audio.';

  final PendingMediaStore pendingStore;
  final MessengerMediaSendOrchestrator? Function() resolveOrchestrator;
  final VoidCallback onChanged;
  final bool Function() isMounted;
  final VoidCallback onToggleRecording;
  final void Function(String phase, Object error) onMediaSendError;
  final Future<void> Function(String message) showSettingsPrompt;

  bool packageRecording = false;
  String? recordingConversationId;
  bool _microphoneDeniedOnce = false;

  bool isPackageRecordingForConversation(String? conversationId) {
    return packageRecording &&
        conversationId != null &&
        conversationId == recordingConversationId;
  }

  Future<void> handleStartRecording(String? conversationId) async {
    final recordingKey = PendingMediaStore.conversationKey(conversationId);
    if (recordingKey == null) {
      return;
    }
    final orchestrator = resolveOrchestrator();
    if (orchestrator == null) {
      onToggleRecording();
      return;
    }
    if (packageRecording || orchestrator.isRecording) {
      return;
    }
    try {
      await orchestrator.startVoiceRecording();
      if (!isMounted()) {
        return;
      }
      packageRecording = true;
      recordingConversationId = recordingKey;
      _microphoneDeniedOnce = false;
      onChanged();
    } catch (error) {
      if (error is MessengerAudioRecordingException) {
        if (error.message == microphonePermissionMessage) {
          if (_microphoneDeniedOnce) {
            await _maybeShowMicrophoneSettingsPrompt();
          } else {
            _microphoneDeniedOnce = true;
          }
          return;
        }
        onMediaSendError('record-start', error.message);
        return;
      }
      onMediaSendError('record-start', error);
    }
  }

  Future<void> _maybeShowMicrophoneSettingsPrompt() async {
    if (kIsWeb || !isMounted()) {
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await showSettingsPrompt(
        'Microphone access is required to record an audio. '
        'If iOS is not showing the permission prompt again, enable it in Settings.',
      );
      return;
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    await showSettingsPrompt(
      'Microphone access is required to record an audio. '
      'Permission is set to "Don\'t ask again" on Android. Enable it in Settings.',
    );
  }

  Future<void> handleFinishRecording(
    String? conversationId, {
    String? fallbackSelectedConversationId,
  }) async {
    final targetConversationId = conversationId ??
        recordingConversationId ??
        fallbackSelectedConversationId;
    if (targetConversationId == null || targetConversationId.isEmpty) {
      return;
    }
    final orchestrator = resolveOrchestrator();
    if (orchestrator == null) {
      onToggleRecording();
      return;
    }
    if (!orchestrator.isRecording && !packageRecording) {
      return;
    }
    try {
      final picked = await orchestrator.finishVoiceRecording();
      if (!isMounted()) {
        return;
      }
      final finishKey = PendingMediaStore.conversationKey(targetConversationId);
      packageRecording = false;
      recordingConversationId = null;
      if (picked != null && finishKey != null) {
        pendingStore.append(finishKey, [picked]);
      }
      onChanged();
    } catch (error) {
      if (isMounted()) {
        packageRecording = false;
        recordingConversationId = null;
        onChanged();
      }
      onMediaSendError('record-stop', error);
    }
  }

  Future<void> handleCancelRecording(
    String? conversationId, {
    String? fallbackSelectedConversationId,
  }) async {
    final targetConversationId = conversationId ??
        recordingConversationId ??
        fallbackSelectedConversationId;
    if (targetConversationId == null || targetConversationId.isEmpty) {
      return;
    }
    final orchestrator = resolveOrchestrator();
    if (orchestrator == null) {
      onToggleRecording();
      return;
    }
    if (!orchestrator.isRecording && !packageRecording) {
      return;
    }
    try {
      await orchestrator.cancelVoiceRecording();
    } catch (error) {
      onMediaSendError('record-cancel', error);
    } finally {
      if (isMounted()) {
        packageRecording = false;
        recordingConversationId = null;
        onChanged();
      }
    }
  }
}
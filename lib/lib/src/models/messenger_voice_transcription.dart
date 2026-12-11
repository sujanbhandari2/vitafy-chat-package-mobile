/// Result returned by [MessengerVoiceTranscriptionFetcher].
class MessengerVoiceTranscriptionResult {
  const MessengerVoiceTranscriptionResult({
    required this.text,
    this.success = true,
  });

  /// Transcribed text. Empty when no speech was detected.
  final String text;

  /// When false, the UI shows an error + retry affordance.
  final bool success;
}

/// Host-provided loader for on-demand voice transcription.
///
/// Called with the active chat [conversationId] and the voice [messageId].
/// Hosts typically call:
/// `POST /api/v1/chat/conversations/{conversationId}/messages/{messageId}/transcribe`
/// and map `data.transcribedMessage` into [MessengerVoiceTranscriptionResult.text].
typedef MessengerVoiceTranscriptionFetcher = Future<MessengerVoiceTranscriptionResult>
    Function(String conversationId, String messageId);

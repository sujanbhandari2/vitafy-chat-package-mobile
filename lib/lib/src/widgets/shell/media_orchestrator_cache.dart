import '../../client/chat_auth.dart';
import '../../client/chat_client.dart';
import '../messenger_media_send_orchestrator.dart';

/// Caches [MessengerMediaSendOrchestrator] for identical client/auth/picker.
class MediaOrchestratorCache {
  MessengerMediaSendOrchestrator? _orchestrator;
  ChatClient? _client;
  ChatAuth? _auth;
  String? _senderId;
  MessengerMediaPicker? _picker;
  MessengerAudioRecorder? _recorder;

  MessengerMediaSendOrchestrator? resolve({
    required bool enablePackageMediaSending,
    required ChatClient? client,
    required ChatAuth? auth,
    required String? senderId,
    MessengerMediaPicker? picker,
    MessengerAudioRecorder? recorder,
  }) {
    if (!enablePackageMediaSending) {
      clear();
      return null;
    }
    if (client == null ||
        auth == null ||
        senderId == null ||
        senderId.isEmpty) {
      clear();
      return null;
    }
    final hasSameConfig = _orchestrator != null &&
        identical(_client, client) &&
        identical(_auth, auth) &&
        _senderId == senderId &&
        identical(_picker, picker) &&
        identical(_recorder, recorder);
    if (hasSameConfig) {
      return _orchestrator;
    }
    final orchestrator = MessengerMediaSendOrchestrator(
      client: client,
      auth: auth,
      senderId: senderId,
      picker: picker,
      recorder: recorder,
    );
    _orchestrator = orchestrator;
    _client = client;
    _auth = auth;
    _senderId = senderId;
    _picker = picker;
    _recorder = recorder;
    return orchestrator;
  }

  void clear() {
    _orchestrator = null;
    _client = null;
    _auth = null;
    _senderId = null;
    _picker = null;
    _recorder = null;
  }
}

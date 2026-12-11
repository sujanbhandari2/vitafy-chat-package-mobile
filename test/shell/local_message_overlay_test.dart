import 'package:flutter_test/flutter_test.dart';
import 'package:health_messenger_ui/lib/src/models/messenger_message.dart';
import 'package:health_messenger_ui/lib/src/models/messenger_message_attachment.dart';
import 'package:health_messenger_ui/lib/src/widgets/shell/local_message_overlay.dart';

MessengerChatMessage msg(
  String id, {
  DateTime? at,
  List<MessengerMessageAttachment> attachments = const [],
  bool isUploading = false,
}) {
  return MessengerChatMessage(
    id: id,
    senderId: 'me',
    senderLabel: 'Me',
    type: MessengerMessageType.text,
    content: id,
    createdAt: at ?? DateTime.utc(2026, 1, 1),
    attachments: attachments,
    isUploading: isUploading,
  );
}

void main() {
  test('merge prefers local attachments when host echo has none', () {
    final host = [msg('m1')];
    final local = [
      msg(
        'm1',
        attachments: const [
          MessengerMessageAttachment(
            url: 'https://example.com/a.png',
            kind: MessengerMessageAttachmentKind.image,
          ),
        ],
      ),
      msg('m2', at: DateTime.utc(2026, 1, 2)),
    ];
    final merged = LocalMessageOverlay.merge(
      hostMessages: host,
      localMessages: local,
      conversationId: 'c1',
    );
    expect(merged.map((e) => e.id), ['m1', 'm2']);
    expect(merged.first.attachments, isNotEmpty);
  });

  test('upsert remove and upload progress/failure', () {
    final overlay = LocalMessageOverlay();
    overlay.upsert('c1', msg('m1', isUploading: true));
    overlay.updateUploadProgress('c1', 'm1', 0.5);
    expect(overlay.byConversation['c1']!.single.uploadProgress, 0.5);
    expect(overlay.byConversation['c1']!.single.isUploading, isTrue);

    overlay.updateUploadFailure('c1', 'm1');
    expect(overlay.byConversation['c1']!.single.isUploadFailed, isTrue);
    expect(overlay.byConversation['c1']!.single.isUploading, isFalse);

    overlay.remove('c1', 'm1');
    expect(overlay.byConversation['c1'], isNull);
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:health_messenger_ui/lib/src/models/messenger_message.dart';
import 'package:health_messenger_ui/lib/src/models/messenger_message_attachment.dart';
import 'package:health_messenger_ui/lib/src/widgets/shell/outgoing_media_sender.dart';

void main() {
  test('pendingMediaFromFailedMessage rebuilds from attachments', () {
    final failed = MessengerChatMessage(
      id: 'x',
      senderId: 'me',
      senderLabel: 'Me',
      type: MessengerMessageType.image,
      content: '',
      createdAt: DateTime(2024),
      isUploadFailed: true,
      attachments: [
        MessengerMessageAttachment(
          url: '/tmp/a.jpg',
          fileName: 'a.jpg',
          kind: MessengerMessageAttachmentKind.image,
        ),
      ],
    );

    final pending = OutgoingMediaSender.pendingMediaFromFailedMessage(failed);
    expect(pending, hasLength(1));
    expect(pending.first.displayName, 'a.jpg');
    expect(pending.first.file, isA<File>());
  });

  test('pendingMediaFromFailedMessage falls back to content path', () {
    final failed = MessengerChatMessage(
      id: 'x',
      senderId: 'me',
      senderLabel: 'Me',
      type: MessengerMessageType.voice,
      content: '/tmp/voice.m4a',
      createdAt: DateTime(2024),
      isUploadFailed: true,
    );

    final pending = OutgoingMediaSender.pendingMediaFromFailedMessage(failed);
    expect(pending.single.file.path, '/tmp/voice.m4a');
    expect(pending.single.displayName, 'voice.m4a');
  });
}
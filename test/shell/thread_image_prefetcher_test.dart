import 'package:flutter_test/flutter_test.dart';
import 'package:health_messenger_ui/lib/src/models/messenger_message.dart';
import 'package:health_messenger_ui/lib/src/models/messenger_message_attachment.dart';
import 'package:health_messenger_ui/lib/src/widgets/shell/thread_image_prefetcher.dart';

void main() {
  test('collectImageUrls resolves attachment and legacy content images', () {
    final messages = [
      MessengerChatMessage(
        id: '1',
        senderId: 'u',
        senderLabel: 'U',
        type: MessengerMessageType.image,
        content: '/rel/photo.jpg',
        createdAt: DateTime(2024),
        attachments: [
          MessengerMessageAttachment(
            url: 'thumb.png',
            kind: MessengerMessageAttachmentKind.image,
          ),
        ],
      ),
      MessengerChatMessage(
        id: '2',
        senderId: 'u',
        senderLabel: 'U',
        type: MessengerMessageType.text,
        content: 'hi',
        createdAt: DateTime(2024),
      ),
    ];

    final urls = ThreadImagePrefetcher.collectImageUrls(
      messages: messages,
      resolveMediaUrl: (url) => 'https://cdn.example/$url',
    );

    expect(urls, {
      'https://cdn.example/thumb.png',
      'https://cdn.example//rel/photo.jpg',
    });
  });

  test('computeMediaBaseOrigin prefers explicit mediaBaseUrl', () {
    expect(
      ThreadImagePrefetcher.computeMediaBaseOrigin(
        mediaBaseUrl: 'https://api.example.com/v1/',
      ),
      'https://api.example.com/v1',
    );
  });
}
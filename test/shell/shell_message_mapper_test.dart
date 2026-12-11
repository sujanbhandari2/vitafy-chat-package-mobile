import 'package:flutter_test/flutter_test.dart';
import 'package:health_messenger_ui/lib/src/client/models/chat_message.dart';
import 'package:health_messenger_ui/lib/src/models/messenger_message.dart';
import 'package:health_messenger_ui/lib/src/widgets/messenger_media_send_orchestrator.dart';
import 'package:health_messenger_ui/lib/src/widgets/shell/shell_message_mapper.dart';

void main() {
  test('toUiType and toBackendType round-trip media kinds', () {
    expect(
      ShellMessageMapper.toUiType(MessageType.image),
      MessengerMessageType.image,
    );
    expect(
      ShellMessageMapper.toBackendType(MessengerMessageType.voice),
      MessageType.voice,
    );
    expect(
      ShellMessageMapper.mediaKindForMessageType(MessageType.video),
      MessengerMediaKind.video,
    );
  });

  test('fileNameFromPath extracts basename', () {
    expect(ShellMessageMapper.fileNameFromPath('/a/b/c.pdf'), 'c.pdf');
    expect(ShellMessageMapper.fileNameFromPath(''), 'attachment');
    expect(ShellMessageMapper.fileNameFromPath(r'C:\x\y.png'), 'y.png');
  });

  test('shellReplyToPreview uses media labels when content empty', () {
    const mapper = ShellMessageMapper(
      currentUserId: 'me',
      currentUserName: 'Me',
    );
    final preview = mapper.shellReplyToPreview(
      ReplyToMessage(
        id: 'p1',
        senderId: 'u1',
        type: MessageType.image,
        content: '',
        createdAt: DateTime.utc(2026),
      ),
    );
    expect(preview, 'Photo');
  });

  test('toUiMessage maps transcribedMessage and trims empty', () {
    const mapper = ShellMessageMapper(
      currentUserId: 'me',
      currentUserName: 'Me',
    );
    final withText = ChatMessage(
      id: 'm1',
      conversationId: 'c1',
      tenantId: 't1',
      senderId: 'u1',
      type: MessageType.voice,
      content: '',
      attachments: const [],
      replyToMessageId: null,
      replyTo: null,
      translatedMessage: null,
      transcribedMessage: '  hello there  ',
      editedAt: null,
      deletedAt: null,
      createdAt: DateTime.utc(2026),
      reactions: const [],
      deliveredReceipts: const [],
      readReceipts: const [],
    );
    expect(mapper.toUiMessage(withText).transcribedMessage, 'hello there');

    final blank = ChatMessage(
      id: 'm2',
      conversationId: 'c1',
      tenantId: 't1',
      senderId: 'u1',
      type: MessageType.voice,
      content: '',
      attachments: const [],
      replyToMessageId: null,
      replyTo: null,
      translatedMessage: null,
      transcribedMessage: '   ',
      editedAt: null,
      deletedAt: null,
      createdAt: DateTime.utc(2026),
      reactions: const [],
      deliveredReceipts: const [],
      readReceipts: const [],
    );
    expect(mapper.toUiMessage(blank).transcribedMessage, isNull);
  });
}

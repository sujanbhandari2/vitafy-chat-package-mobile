import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_messenger_ui/lib/health_messenger_ui.dart';
import 'package:health_messenger_ui/lib/src/client/models/chat_message.dart';
import 'package:health_messenger_ui/lib/src/widgets/messenger_media_send_orchestrator.dart';

/// Behavioral baseline for Phase 2 shell extraction. Keep these passing after
/// moving shell logic into widgets/shell/* helpers.
void main() {
  testWidgets(
      'desktop selection reports thread visibility then text send fires onSend',
      (tester) async {
    final composer = TextEditingController();
    final scroll = ScrollController();
    addTearDown(() {
      composer.dispose();
      scroll.dispose();
    });

    const user = MessengerUser(id: 'u1', username: 'alice_jones');
    final conversation = MessengerConversation(
      id: 'c1',
      title: 'Alice Jones',
      subtitle: 'Hello',
      avatarLabel: 'A',
      createdAt: DateTime.utc(2026),
      peerUsers: const [user],
    );

    final visibility = <bool>[];
    var sendCount = 0;
    String? selectedId;

    await tester.pumpWidget(
      MaterialApp(
        home: MessengerTheme(
          data: const MessengerThemeData(),
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return MessengerChatShell(
                  currentUserId: 'me',
                  currentUserName: 'Me',
                  conversations: [conversation],
                  users: const [user],
                  selectedConversationId: selectedId,
                  messages: const [],
                  composerController: composer,
                  messagesScrollController: scroll,
                  isSending: false,
                  isRecording: false,
                  desktopBreakpoint: 400,
                  onRefresh: () async {},
                  onLogout: () {},
                  onSelectConversation: (id) async {
                    setState(() => selectedId = id);
                  },
                  onOpenDirectChat: (_) async {},
                  onSend: () => sendCount++,
                  onPickImage: () {},
                  onPickAudio: () {},
                  onToggleRecording: () {},
                  onThreadVisibilityChanged: visibility.add,
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Alice Jones'));
    await tester.pumpAndSettle();

    expect(selectedId, 'c1');
    expect(visibility, isNotEmpty);
    expect(visibility.last, isTrue);

    composer.text = 'hello';
    final composerBar =
        tester.widget<MessengerComposerBar>(find.byType(MessengerComposerBar));
    composerBar.onSend();
    await tester.pump();
    expect(sendCount, 1);
  });

  testWidgets('mobile tap opens thread route and back closes it',
      (tester) async {
    final composer = TextEditingController();
    final scroll = ScrollController();
    addTearDown(() {
      composer.dispose();
      scroll.dispose();
    });

    const user = MessengerUser(id: 'u1', username: 'alice_jones');
    final conversation = MessengerConversation(
      id: 'c1',
      title: 'Alice Jones',
      subtitle: 'Hello',
      avatarLabel: 'A',
      createdAt: DateTime.utc(2026),
      peerUsers: const [user],
    );

    final closed = <String>[];
    final visibility = <bool>[];
    String? selectedId = 'c1';

    await tester.pumpWidget(
      MaterialApp(
        home: MessengerTheme(
          data: const MessengerThemeData(),
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return MessengerChatShell(
                  currentUserId: 'me',
                  currentUserName: 'Me',
                  conversations: [conversation],
                  users: const [user],
                  selectedConversationId: selectedId,
                  messages: const [],
                  composerController: composer,
                  messagesScrollController: scroll,
                  isSending: false,
                  isRecording: false,
                  desktopBreakpoint: 2000,
                  onRefresh: () async {},
                  onLogout: () {},
                  onSelectConversation: (id) async {
                    setState(() => selectedId = id);
                  },
                  onOpenDirectChat: (_) async {},
                  onSend: () {},
                  onPickImage: () {},
                  onPickAudio: () {},
                  onToggleRecording: () {},
                  onMobileThreadClosed: closed.add,
                  onThreadVisibilityChanged: visibility.add,
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chats'), findsOneWidget);

    await tester.tap(find.text('Alice Jones'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
    expect(visibility, contains(true));

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Chats'), findsOneWidget);
    expect(closed, contains('c1'));
  });

  testWidgets('media send failure shows retry and retry re-attempts upload',
      (tester) async {
    final composer = TextEditingController();
    final scroll = ScrollController();
    addTearDown(() {
      composer.dispose();
      scroll.dispose();
    });

    const user = MessengerUser(id: 'u1', username: 'alice_jones');
    final conversation = MessengerConversation(
      id: 'c1',
      title: 'Alice Jones',
      subtitle: 'Hello',
      avatarLabel: 'A',
      createdAt: DateTime.utc(2026),
      peerUsers: const [user],
    );
    final client = _AlwaysFailMediaClient();

    await tester.pumpWidget(
      MaterialApp(
        home: MessengerTheme(
          data: const MessengerThemeData(),
          child: Scaffold(
            body: MessengerChatShell(
              currentUserId: 'me',
              currentUserName: 'Me',
              conversations: [conversation],
              users: const [user],
              selectedConversationId: 'c1',
              messages: const [],
              composerController: composer,
              messagesScrollController: scroll,
              isSending: false,
              isRecording: false,
              desktopBreakpoint: 200,
              onRefresh: () async {},
              onLogout: () {},
              onSelectConversation: (_) async {},
              onOpenDirectChat: (_) async {},
              onSend: () {},
              onPickImage: () {},
              onPickAudio: () {},
              onToggleRecording: () {},
              enablePackageMediaSending: true,
              mediaChatClient: client,
              mediaChatAuth: const ChatAuth(apiKey: 'k'),
              mediaSenderId: 'me',
              mediaPicker: _QueueingMediaPicker([
                MessengerPickedMedia(
                  file: File('failed.pdf'),
                  messageType: MessageType.file,
                  displayName: 'failed.pdf',
                ),
              ]),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    var composerBar =
        tester.widget<MessengerComposerBar>(find.byType(MessengerComposerBar));
    composerBar.onPickImage();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    composerBar =
        tester.widget<MessengerComposerBar>(find.byType(MessengerComposerBar));
    composerBar.onSend();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(client.sendAttempts, 1);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(client.sendAttempts, 2);
  });
}

class _QueueingMediaPicker implements MessengerMediaPicker {
  const _QueueingMediaPicker(this.items);

  final List<MessengerPickedMedia> items;

  @override
  Future<MessengerPickedMedia?> pick(MessengerMediaKind kind) async {
    if (items.isEmpty) {
      return null;
    }
    return items.first;
  }

  @override
  Future<List<MessengerPickedMedia>> pickMany(MessengerMediaKind kind) async {
    return items;
  }
}

class _AlwaysFailMediaClient extends ChatClient {
  _AlwaysFailMediaClient()
      : super(
          config: const ChatServiceConfig(
            apiBaseUrl: 'https://example.com',
            socketUrl: 'https://example.com',
          ),
        );

  int sendAttempts = 0;

  @override
  Future<ChatAttachment> uploadFile(
    ChatAuth auth,
    File file, {
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    onSendProgress?.call(1, 1);
    return ChatAttachment(
      url: file.path,
      fileName: file.uri.pathSegments.isEmpty
          ? 'attachment'
          : file.uri.pathSegments.last,
    );
  }

  @override
  Future<ChatMessage> sendRestMessage(
    ChatAuth auth, {
    required String conversationId,
    required String senderId,
    required MessageType type,
    String content = '',
    List<ChatAttachment> attachments = const [],
    String? replyToMessageId,
  }) async {
    sendAttempts++;
    throw Exception('send failed');
  }
}

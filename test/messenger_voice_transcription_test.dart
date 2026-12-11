import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_messenger_ui/lib/health_messenger_ui.dart';
import 'package:health_messenger_ui/lib/src/widgets/message_bubble/messenger_default_message_content.dart';
import 'package:health_messenger_ui/lib/src/widgets/message_bubble/messenger_voice_transcription.dart';
import 'package:health_messenger_ui/lib/src/widgets/message_bubble/messenger_voice_transcription_scope.dart';

MessengerChatMessage _voiceMessage({
  String id = 'voice-1',
  String? transcribedMessage,
}) {
  return MessengerChatMessage(
    id: id,
    senderId: 'u1',
    senderLabel: 'Alice',
    type: MessengerMessageType.voice,
    content: '/tmp/sample.m4a',
    createdAt: DateTime.utc(2026),
    transcribedMessage: transcribedMessage,
  );
}

Widget _harness({
  required MessengerChatMessage message,
  required bool enabled,
  String? conversationId = '177',
  MessengerVoiceTranscriptionFetcher? fetcher,
  MessengerVoiceTranscriptionCache? cache,
}) {
  return MaterialApp(
    home: MessengerTheme(
      data: const MessengerThemeData(),
      child: MessengerVoiceTranscriptionScope(
        enabled: enabled,
        conversationId: conversationId,
        fetcher: fetcher,
        cache: cache ?? MessengerVoiceTranscriptionCache(),
        child: Scaffold(
          body: MessengerDefaultMessageContent(
            message: message,
            textColor: Colors.white,
            mutedColor: Colors.white70,
            attachmentCaptionStyle: const TextStyle(color: Colors.white70),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('disabled scope hides View Transcription', (tester) async {
    await tester.pumpWidget(
      _harness(
        message: _voiceMessage(),
        enabled: false,
        fetcher: (_, __) async =>
            const MessengerVoiceTranscriptionResult(text: 'hello'),
      ),
    );
    await tester.pump();

    expect(find.text('View Transcription'), findsNothing);
  });

  testWidgets('enabled without fetcher or seed hides row', (tester) async {
    await tester.pumpWidget(
      _harness(
        message: _voiceMessage(),
        enabled: true,
      ),
    );
    await tester.pump();

    expect(find.text('View Transcription'), findsNothing);
  });

  testWidgets('enabled with seed shows row and expands without fetch',
      (tester) async {
    await tester.pumpWidget(
      _harness(
        message: _voiceMessage(transcribedMessage: 'Already transcribed'),
        enabled: true,
      ),
    );
    await tester.pump();

    expect(find.text('View Transcription'), findsOneWidget);
    await tester.tap(find.text('View Transcription'));
    await tester.pump();

    expect(find.text('Already transcribed'), findsOneWidget);
    expect(find.text('View Transcription'), findsNothing);

    await tester.tap(find.text('Already transcribed'));
    await tester.pump();
    expect(find.text('View Transcription'), findsOneWidget);
  });

  testWidgets('enabled with fetcher loads text on tap', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _harness(
        message: _voiceMessage(),
        enabled: true,
        fetcher: (conversationId, messageId) async {
          calls += 1;
          expect(conversationId, '177');
          expect(messageId, 'voice-1');
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return const MessengerVoiceTranscriptionResult(text: 'Hello world');
        },
      ),
    );
    await tester.pump();

    expect(find.text('View Transcription'), findsOneWidget);
    await tester.tap(find.text('View Transcription'));
    await tester.pump();
    expect(find.text('View Transcription'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(MessengerVoiceTranscription),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 30));
    expect(find.text('Hello world'), findsOneWidget);
    expect(calls, 1);

    await tester.tap(find.text('Hello world'));
    await tester.pump();
    expect(find.text('View Transcription'), findsOneWidget);
  });

  testWidgets('fetcher failure shows error and retry', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _harness(
        message: _voiceMessage(),
        enabled: true,
        fetcher: (conversationId, messageId) async {
          calls += 1;
          expect(conversationId, '177');
          expect(messageId, 'voice-1');
          if (calls == 1) {
            return const MessengerVoiceTranscriptionResult(
              text: '',
              success: false,
            );
          }
          return const MessengerVoiceTranscriptionResult(text: 'Recovered');
        },
      ),
    );
    await tester.pump();

    await tester.tap(find.text('View Transcription'));
    await tester.pump();
    await tester.pump();

    expect(
      find.text(
        'Transcription failed for this voice message. Please try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Recovered'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('empty transcription shows No voice detected', (tester) async {
    await tester.pumpWidget(
      _harness(
        message: _voiceMessage(),
        enabled: true,
        fetcher: (_, __) async =>
            const MessengerVoiceTranscriptionResult(text: ''),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('View Transcription'));
    await tester.pump();
    await tester.pump();

    expect(find.text('No voice detected'), findsOneWidget);
  });

  test('MessengerVoiceTranscriptionResult exports from barrel', () {
    const result = MessengerVoiceTranscriptionResult(text: 'x', success: true);
    expect(result.text, 'x');
    expect(result.success, isTrue);
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:health_messenger_ui/lib/src/client/models/chat_message.dart';
import 'package:health_messenger_ui/lib/src/widgets/messenger_media_send_orchestrator.dart';
import 'package:health_messenger_ui/lib/src/widgets/shell/pending_media_store.dart';

void main() {
  MessengerPickedMedia media(String name) => MessengerPickedMedia(
        file: File(name),
        messageType: MessageType.file,
        displayName: name,
      );

  test('conversationKey trims empty to null', () {
    expect(PendingMediaStore.conversationKey(null), isNull);
    expect(PendingMediaStore.conversationKey(''), isNull);
    expect(PendingMediaStore.conversationKey('  '), isNull);
    expect(PendingMediaStore.conversationKey(' c1 '), 'c1');
  });

  test('append remove replace clear setAll', () {
    final store = PendingMediaStore();
    store.append('c1', [media('a.pdf'), media('b.pdf')]);
    expect(store.pendingForKey('c1').map((e) => e.displayName),
        ['a.pdf', 'b.pdf']);

    store.removeAt('c1', 0);
    expect(store.pendingForKey('c1').single.displayName, 'b.pdf');

    store.replaceAt('c1', 0, media('c.pdf'));
    expect(store.pendingForKey('c1').single.displayName, 'c.pdf');

    store.setAll('c1', [media('d.pdf')]);
    expect(store.pendingForKey('c1').single.displayName, 'd.pdf');

    store.clear('c1');
    expect(store.pendingForKey('c1'), isEmpty);
  });

  test('markSending toggles set', () {
    final store = PendingMediaStore();
    store.markSending('c1', sending: true);
    expect(store.isSending('c1'), isTrue);
    store.markSending('c1', sending: false);
    expect(store.isSending('c1'), isFalse);
  });
}

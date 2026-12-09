import 'package:flutter_test/flutter_test.dart';
import 'package:health_messenger_ui/lib/src/client/chat_api_response_util.dart';

Map<String, dynamic> _user({required String id, required String email}) {
  return <String, dynamic>{
    'id': id,
    'tenantId': '1',
    'email': email,
    'name': 'User $id',
    'status': 'ACTIVE',
    'isOnline': false,
  };
}

void main() {
  group('chatExtractItemList', () {
    test('parses QA v4 paginated envelope with items', () {
      final payload = <String, dynamic>{
        'items': [
          _user(id: '1', email: 'a@example.com'),
          _user(id: '2', email: 'b@example.com'),
        ],
        'page': 1,
        'pageSize': 20,
        'total': 2,
      };

      final items = chatExtractItemList(payload);
      expect(items, hasLength(2));
      expect(items.first['id'], '1');
      expect(items.last['email'], 'b@example.com');
    });

    test('parses legacy bare array after unwrap', () {
      final payload = <dynamic>[
        _user(id: '10', email: 'legacy@example.com'),
      ];

      final items = chatExtractItemList(payload);
      expect(items, hasLength(1));
      expect(items.single['id'], '10');
    });

    test('falls back to nested data or users keys', () {
      expect(
        chatExtractItemList({
          'users': [_user(id: '3', email: 'u@example.com')],
        }),
        hasLength(1),
      );
      expect(
        chatExtractItemList({
          'data': [_user(id: '4', email: 'd@example.com')],
        }),
        hasLength(1),
      );
    });

    test('throws a clear StateError for unexpected shapes', () {
      expect(
        () => chatExtractItemList({'page': 1, 'total': 0}),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('items/data/users'),
          ),
        ),
      );
    });
  });

  group('chatReadPageMeta', () {
    test('reads page meta from QA envelope', () {
      final meta = chatReadPageMeta({
        'items': [_user(id: '1', email: 'a@example.com')],
        'page': 2,
        'pageSize': 100,
        'total': 540,
      });
      expect(meta.page, 2);
      expect(meta.pageSize, 100);
      expect(meta.total, 540);
    });

    test('synthesizes meta for bare list', () {
      final meta = chatReadPageMeta([
        _user(id: '1', email: 'a@example.com'),
        _user(id: '2', email: 'b@example.com'),
      ]);
      expect(meta.page, 1);
      expect(meta.pageSize, 2);
      expect(meta.total, 2);
    });
  });

  group('chatHasMoreUsersPages', () {
    test('stops when page*pageSize covers total', () {
      final meta = const ChatListPageMeta(page: 6, pageSize: 100, total: 540);
      final items = List.generate(
        40,
        (i) => _user(id: '$i', email: 'u$i@example.com'),
      );
      expect(chatHasMoreUsersPages(meta: meta, items: items), isFalse);
    });

    test('continues when a full page remains below total', () {
      final meta = const ChatListPageMeta(page: 1, pageSize: 100, total: 540);
      final items = List.generate(
        100,
        (i) => _user(id: '$i', email: 'u$i@example.com'),
      );
      expect(chatHasMoreUsersPages(meta: meta, items: items), isTrue);
    });

    test('stops on empty page', () {
      final meta = const ChatListPageMeta(page: 2, pageSize: 100, total: 540);
      expect(chatHasMoreUsersPages(meta: meta, items: const []), isFalse);
    });

    test('aggregating two pages covers multi-page directory', () {
      final page1 = List.generate(
        100,
        (i) => _user(id: '${i + 1}', email: 'p1_$i@example.com'),
      );
      final page2 = List.generate(
        40,
        (i) => _user(id: '${i + 101}', email: 'p2_$i@example.com'),
      );

      final meta1 = chatReadPageMeta({
        'items': page1,
        'page': 1,
        'pageSize': 100,
        'total': 140,
      });
      expect(chatHasMoreUsersPages(meta: meta1, items: page1), isTrue);

      final meta2 = chatReadPageMeta({
        'items': page2,
        'page': 2,
        'pageSize': 100,
        'total': 140,
      });
      expect(chatHasMoreUsersPages(meta: meta2, items: page2), isFalse);

      final aggregated = [...page1, ...page2];
      expect(aggregated, hasLength(140));
    });
  });

  group('chatResolveUsersPageSize', () {
    test('defaults to 100 and clamps to server max', () {
      expect(chatResolveUsersPageSize(), 100);
      expect(chatResolveUsersPageSize(pageSize: 20), 20);
      expect(chatResolveUsersPageSize(limit: 50), 50);
      expect(chatResolveUsersPageSize(pageSize: 250), 100);
      expect(chatResolveUsersPageSize(pageSize: 0), 1);
    });
  });
}

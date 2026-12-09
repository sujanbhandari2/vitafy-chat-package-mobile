/// Helpers for parsing Vitafy chat REST list payloads after the outer
/// `{ success, data }` envelope has been unwrapped.
library;

/// Page metadata from QA v4–style list envelopes (`items` + pagination fields).
class ChatListPageMeta {
  const ChatListPageMeta({
    required this.page,
    required this.pageSize,
    required this.total,
  });

  final int page;
  final int pageSize;
  final int total;
}

/// Converts a JSON object (or Map-like) into `Map<String, dynamic>`.
Map<String, dynamic> chatAsMap(dynamic value) {
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  throw StateError('Expected JSON object, got ${value.runtimeType}');
}

/// Extracts a list of JSON objects from either:
/// - a bare `List` (legacy `GET /chat/users` / conversations), or
/// - a paginated object with `items`, nested `data`, or `users`.
List<Map<String, dynamic>> chatExtractItemList(dynamic value) {
  if (value is List) {
    return value.map(chatAsMap).toList(growable: false);
  }
  if (value is Map) {
    for (final key in const ['items', 'data', 'users']) {
      final candidate = value[key];
      if (candidate is List) {
        return candidate.map(chatAsMap).toList(growable: false);
      }
    }
    throw StateError(
      'Expected list envelope with items/data/users, got Map keys: '
      '${value.keys.map((k) => k.toString()).join(', ')}',
    );
  }
  throw StateError(
    'Expected JSON array or paginated object, got ${value.runtimeType}',
  );
}

/// Reads `page`, `pageSize`, and `total` from a paginated map.
/// When [value] is a bare list, returns defaults for a single synthetic page.
ChatListPageMeta chatReadPageMeta(
  dynamic value, {
  int defaultPage = 1,
  int defaultPageSize = 20,
}) {
  if (value is List) {
    return ChatListPageMeta(
      page: defaultPage,
      pageSize: value.isEmpty ? defaultPageSize : value.length,
      total: value.length,
    );
  }
  if (value is! Map) {
    return ChatListPageMeta(
      page: defaultPage,
      pageSize: defaultPageSize,
      total: 0,
    );
  }
  final page = _asPositiveInt(value['page'], defaultPage);
  final pageSize = _asPositiveInt(
    value['pageSize'] ?? value['limit'],
    defaultPageSize,
  );
  final items = chatExtractItemList(value);
  final total = _asNonNegativeInt(value['total'], items.length);
  return ChatListPageMeta(page: page, pageSize: pageSize, total: total);
}

int _asPositiveInt(dynamic raw, int fallback) {
  if (raw is int && raw >= 1) return raw;
  if (raw is num && raw.toInt() >= 1) return raw.toInt();
  if (raw is String) {
    final parsed = int.tryParse(raw.trim());
    if (parsed != null && parsed >= 1) return parsed;
  }
  return fallback;
}

int _asNonNegativeInt(dynamic raw, int fallback) {
  if (raw is int && raw >= 0) return raw;
  if (raw is num && raw.toInt() >= 0) return raw.toInt();
  if (raw is String) {
    final parsed = int.tryParse(raw.trim());
    if (parsed != null && parsed >= 0) return parsed;
  }
  return fallback;
}

/// Resolves effective `pageSize` for directory fetches (server max is 100).
int chatResolveUsersPageSize({int? pageSize, int? limit, int defaultSize = 100}) {
  final raw = pageSize ?? limit ?? defaultSize;
  if (raw < 1) return 1;
  if (raw > 100) return 100;
  return raw;
}

/// Whether another page should be fetched after receiving [items] for [meta].
bool chatHasMoreUsersPages({
  required ChatListPageMeta meta,
  required List<Map<String, dynamic>> items,
}) {
  if (items.isEmpty) return false;
  if (meta.total > 0 && meta.page * meta.pageSize >= meta.total) {
    return false;
  }
  // Incomplete last page when total is unknown or mismatched.
  if (items.length < meta.pageSize) return false;
  return true;
}

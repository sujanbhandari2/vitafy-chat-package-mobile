import 'dart:async';

import '../../client/chat_auth.dart';
import '../../client/chat_client.dart';
import '../../media/messenger_media_cache.dart';
import '../../models/messenger_message.dart';
import '../../models/messenger_message_attachment.dart';

/// Debounced thread image prefetch (extracted from [MessengerChatShell]).
class ThreadImagePrefetcher {
  ThreadImagePrefetcher({
    required MessengerMediaCache mediaCache,
    required List<MessengerChatMessage> Function() messages,
    required bool Function() isMounted,
    required String? Function() mediaBaseOrigin,
    required Map<String, String> Function() staticMediaHeaders,
    required Future<Map<String, String>> Function(String url)? headersForUrl,
  })  : _mediaCache = mediaCache,
        _messages = messages,
        _isMounted = isMounted,
        _mediaBaseOrigin = mediaBaseOrigin,
        _staticMediaHeaders = staticMediaHeaders,
        _headersForUrl = headersForUrl;

  final MessengerMediaCache _mediaCache;
  final List<MessengerChatMessage> Function() _messages;
  final bool Function() _isMounted;
  final String? Function() _mediaBaseOrigin;
  final Map<String, String> Function() _staticMediaHeaders;
  final Future<Map<String, String>> Function(String url)? _headersForUrl;

  Timer? _debounce;

  static String? computeMediaBaseOrigin({
    String? mediaBaseUrl,
    ChatClient? mediaChatClient,
  }) {
    final explicit = mediaBaseUrl?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return messengerMediaServerOrigin(explicit);
    }
    final apiBase = mediaChatClient?.config.apiBaseUrl.trim() ?? '';
    if (apiBase.isEmpty) {
      return null;
    }
    return messengerMediaServerOrigin(apiBase);
  }

  static String resolveMediaUrl(String url, {String? mediaBaseOrigin}) {
    return messengerAbsoluteMediaUrl(url, baseOrigin: mediaBaseOrigin);
  }

  static Map<String, String> resolvedStaticMediaHeaders({
    Map<String, String>? mediaCacheHeaders,
    ChatAuth? mediaChatAuth,
  }) {
    if (mediaCacheHeaders != null && mediaCacheHeaders.isNotEmpty) {
      return mediaCacheHeaders;
    }
    return mediaChatAuth?.toApiHeaders() ?? const {};
  }

  static Map<String, String> mediaHeadersForUrl(
    String url, {
    required Map<String, String> staticHeaders,
    String? mediaBaseOrigin,
  }) {
    return messengerHeadersForMediaUrl(
      url,
      headers: staticHeaders,
      mediaBaseOrigin: mediaBaseOrigin,
    );
  }

  /// Collects up to [maxUrls] absolute image URLs from [messages].
  static Set<String> collectImageUrls({
    required List<MessengerChatMessage> messages,
    required String Function(String url) resolveMediaUrl,
    int maxUrls = 24,
  }) {
    final urls = <String>{};
    for (final message in messages) {
      for (final att in message.attachments) {
        if (att.kind == MessengerMessageAttachmentKind.image &&
            att.url.trim().isNotEmpty) {
          urls.add(resolveMediaUrl(att.url));
        }
      }
      if (message.type == MessengerMessageType.image &&
          message.content.trim().isNotEmpty) {
        urls.add(resolveMediaUrl(message.content));
      }
      if (urls.length >= maxUrls) {
        break;
      }
    }
    return urls;
  }

  String resolveUrl(String url) {
    return resolveMediaUrl(url, mediaBaseOrigin: _mediaBaseOrigin());
  }

  Map<String, String> headersForUrl(String url) {
    return mediaHeadersForUrl(
      url,
      staticHeaders: _staticMediaHeaders(),
      mediaBaseOrigin: _mediaBaseOrigin(),
    );
  }

  void schedulePrefetch() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!_isMounted()) {
        return;
      }
      unawaited(prefetchThreadImages());
    });
  }

  Future<void> prefetchThreadImages() async {
    final origin = _mediaBaseOrigin();
    final urls = collectImageUrls(
      messages: _messages(),
      resolveMediaUrl: (url) => resolveMediaUrl(url, mediaBaseOrigin: origin),
    );
    if (urls.isEmpty) {
      return;
    }
    final limited = urls.take(24);
    final dynamicHeaders = _headersForUrl;
    if (dynamicHeaders != null) {
      for (final url in limited) {
        final headers = await dynamicHeaders(url);
        await _mediaCache.getFile(
          url,
          headers: mediaHeadersForUrl(
            url,
            staticHeaders: headers,
            mediaBaseOrigin: origin,
          ),
        );
      }
      return;
    }
    for (final url in limited) {
      await _mediaCache.getFile(url, headers: headersForUrl(url));
    }
  }

  void dispose() {
    _debounce?.cancel();
    _debounce = null;
  }
}
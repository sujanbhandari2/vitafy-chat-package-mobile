import 'package:flutter/material.dart';

import '../../models/messenger_voice_transcription.dart';

/// Per-message transcription UI state shared across list rebuilds.
class MessengerVoiceTranscriptionEntry {
  MessengerVoiceTranscriptionEntry({
    this.text,
    this.isLoading = false,
    this.isExpanded = false,
    this.error,
  });

  String? text;
  bool isLoading;
  bool isExpanded;
  String? error;

  bool get hasError => error != null && error!.isNotEmpty;
}

/// In-memory cache keyed by message id (CometChat AudioToTextViewmodel maps).
class MessengerVoiceTranscriptionCache extends ChangeNotifier {
  final Map<String, MessengerVoiceTranscriptionEntry> _entries = {};

  MessengerVoiceTranscriptionEntry entryFor(String messageId) {
    return _entries.putIfAbsent(
      messageId,
      () => MessengerVoiceTranscriptionEntry(),
    );
  }

  /// Seeds cached text without notifying. Safe during build / didChangeDependencies;
  /// the calling widget reads [entryFor] in the same frame.
  void seedIfAbsent(String messageId, String? initialText) {
    final trimmed = initialText?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return;
    }
    final entry = entryFor(messageId);
    if (entry.text == null || entry.text!.trim().isEmpty) {
      entry.text = trimmed;
    }
  }

  void toggleExpanded(String messageId) {
    final entry = entryFor(messageId);
    entry.isExpanded = !entry.isExpanded;
    notifyListeners();
  }

  void setExpanded(String messageId, bool expanded) {
    final entry = entryFor(messageId);
    if (entry.isExpanded == expanded) {
      return;
    }
    entry.isExpanded = expanded;
    notifyListeners();
  }

  void clearError(String messageId) {
    final entry = entryFor(messageId);
    if (entry.error == null) {
      return;
    }
    entry.error = null;
    notifyListeners();
  }

  void setError(String messageId, String message) {
    final entry = entryFor(messageId);
    entry.error = message;
    entry.isLoading = false;
    entry.isExpanded = true;
    notifyListeners();
  }

  Future<void> fetch({
    required String conversationId,
    required String messageId,
    required MessengerVoiceTranscriptionFetcher fetcher,
  }) async {
    final entry = entryFor(messageId);
    entry.isLoading = true;
    entry.error = null;
    notifyListeners();

    try {
      final result = await fetcher(conversationId, messageId);
      if (!result.success) {
        entry.error = 'Transcription failed for this voice message. '
            'Please try again.';
        entry.text = entry.text;
        entry.isExpanded = true;
      } else {
        entry.text = result.text;
        entry.error = null;
        entry.isExpanded = true;
      }
    } catch (e) {
      entry.error = e.toString();
      entry.isExpanded = true;
    }

    entry.isLoading = false;
    notifyListeners();
  }
}

/// Provides voice-transcription enablement, fetcher, and cache to descendants.
class MessengerVoiceTranscriptionScope extends InheritedNotifier<
    MessengerVoiceTranscriptionCache> {
  const MessengerVoiceTranscriptionScope({
    super.key,
    required this.enabled,
    required this.cache,
    this.conversationId,
    this.fetcher,
    required super.child,
  }) : super(notifier: cache);

  final bool enabled;

  /// Active chat id for [fetcher] (`POST .../conversations/{id}/messages/...`).
  final String? conversationId;
  final MessengerVoiceTranscriptionFetcher? fetcher;
  final MessengerVoiceTranscriptionCache cache;

  static MessengerVoiceTranscriptionScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<
        MessengerVoiceTranscriptionScope>();
  }

  static bool isEnabled(BuildContext context) {
    return maybeOf(context)?.enabled ?? false;
  }

  static MessengerVoiceTranscriptionFetcher? fetcherOf(BuildContext context) {
    return maybeOf(context)?.fetcher;
  }

  static MessengerVoiceTranscriptionCache? cacheOf(BuildContext context) {
    return maybeOf(context)?.cache;
  }

  @override
  bool updateShouldNotify(
    covariant MessengerVoiceTranscriptionScope oldWidget,
  ) {
    return enabled != oldWidget.enabled ||
        conversationId != oldWidget.conversationId ||
        !identical(fetcher, oldWidget.fetcher) ||
        !identical(cache, oldWidget.cache) ||
        super.updateShouldNotify(oldWidget);
  }
}

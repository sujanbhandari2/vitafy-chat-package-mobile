import 'package:flutter/material.dart';

import 'messenger_voice_transcription_scope.dart';

/// CometChat-style “View Transcription” row under a voice player.
///
/// Library-private for v1; used from [MessengerDefaultMessageContent] when
/// [MessengerVoiceTranscriptionScope.enabled] is true and a fetcher or
/// [initialTranscribedMessage] is available.
class MessengerVoiceTranscription extends StatefulWidget {
  const MessengerVoiceTranscription({
    super.key,
    required this.messageId,
    required this.textColor,
    required this.mutedColor,
    this.initialTranscribedMessage,
  });

  final String messageId;
  final Color textColor;
  final Color mutedColor;
  final String? initialTranscribedMessage;

  @override
  State<MessengerVoiceTranscription> createState() =>
      _MessengerVoiceTranscriptionState();
}

class _MessengerVoiceTranscriptionState
    extends State<MessengerVoiceTranscription> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cache = MessengerVoiceTranscriptionScope.cacheOf(context);
    cache?.seedIfAbsent(widget.messageId, widget.initialTranscribedMessage);
  }

  @override
  void didUpdateWidget(covariant MessengerVoiceTranscription oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTranscribedMessage !=
            widget.initialTranscribedMessage ||
        oldWidget.messageId != widget.messageId) {
      final cache = MessengerVoiceTranscriptionScope.cacheOf(context);
      cache?.seedIfAbsent(widget.messageId, widget.initialTranscribedMessage);
    }
  }

  Future<void> _onTap() async {
    final scope = MessengerVoiceTranscriptionScope.maybeOf(context);
    if (scope == null || !scope.enabled) {
      return;
    }
    final cache = scope.cache;
    final entry = cache.entryFor(widget.messageId);

    if (entry.isExpanded) {
      cache.toggleExpanded(widget.messageId);
      return;
    }

    if (entry.hasError) {
      // Expand shows error + Retry; tap on container does nothing.
      return;
    }

    final existing = entry.text?.trim();
    if (existing != null && existing.isNotEmpty) {
      cache.setExpanded(widget.messageId, true);
      return;
    }

    final initial = widget.initialTranscribedMessage?.trim();
    if (initial != null && initial.isNotEmpty) {
      cache.seedIfAbsent(widget.messageId, initial);
      cache.setExpanded(widget.messageId, true);
      return;
    }

    final fetcher = scope.fetcher;
    final conversationId = scope.conversationId?.trim() ?? '';
    if (fetcher == null) {
      cache.setExpanded(widget.messageId, true);
      return;
    }
    if (conversationId.isEmpty) {
      cache.setError(
        widget.messageId,
        'Transcription failed for this voice message. Please try again.',
      );
      return;
    }

    await cache.fetch(
      conversationId: conversationId,
      messageId: widget.messageId,
      fetcher: fetcher,
    );
  }

  Future<void> _retry() async {
    final scope = MessengerVoiceTranscriptionScope.maybeOf(context);
    final fetcher = scope?.fetcher;
    final conversationId = scope?.conversationId?.trim() ?? '';
    if (scope == null ||
        !scope.enabled ||
        fetcher == null ||
        conversationId.isEmpty) {
      return;
    }
    scope.cache.clearError(widget.messageId);
    await scope.cache.fetch(
      conversationId: conversationId,
      messageId: widget.messageId,
      fetcher: fetcher,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = MessengerVoiceTranscriptionScope.maybeOf(context);
    if (scope == null || !scope.enabled) {
      return const SizedBox.shrink();
    }

    final entry = scope.cache.entryFor(widget.messageId);
    final baseStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: widget.textColor,
          fontSize: 13,
        ) ??
        TextStyle(color: widget.textColor, fontSize: 13);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: entry.isLoading ? null : _onTap,
        child: Align(
          alignment: Alignment.topLeft,
          child: entry.isLoading
              ? SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: widget.textColor,
                  ),
                )
              : entry.hasError
                  ? _ErrorUi(
                      style: baseStyle,
                      mutedColor: widget.mutedColor,
                      onRetry: scope.fetcher != null ? _retry : null,
                    )
                  : _TranscriptionText(
                      text: entry.text,
                      isExpanded: entry.isExpanded,
                      style: baseStyle,
                      mutedColor: widget.mutedColor,
                    ),
        ),
      ),
    );
  }
}

class _TranscriptionText extends StatelessWidget {
  const _TranscriptionText({
    required this.text,
    required this.isExpanded,
    required this.style,
    required this.mutedColor,
  });

  final String? text;
  final bool isExpanded;
  final TextStyle style;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    if (!isExpanded) {
      return Text(
        'View Transcription',
        style: style.copyWith(color: style.color ?? mutedColor),
      );
    }

    final value = text?.trim() ?? '';
    if (value.isEmpty) {
      return Text(
        'No voice detected',
        style: style.copyWith(color: mutedColor),
      );
    }

    return Text(value, style: style);
  }
}

class _ErrorUi extends StatelessWidget {
  const _ErrorUi({
    required this.style,
    required this.mutedColor,
    this.onRetry,
  });

  final TextStyle style;
  final Color mutedColor;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Transcription failed for this voice message. Please try again.',
          style: style.copyWith(color: mutedColor),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 5),
          GestureDetector(
            onTap: onRetry,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.refresh, size: 20, color: style.color),
                const SizedBox(width: 5),
                Text(
                  'Retry',
                  style: style.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

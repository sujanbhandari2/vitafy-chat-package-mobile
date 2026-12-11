import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../models/messenger_message.dart';
import '../models/messenger_thread_view_overrides.dart';
import '../theme/messenger_theme.dart';
import 'messenger_avatar.dart';
import 'messenger_host_chrome.dart';
import 'message_bubble/bubble_quoted_reply.dart';
import 'message_bubble/delete_message_dialog.dart';
import 'message_bubble/delivery_tick.dart';
import 'message_bubble/messenger_default_message_content.dart';
import 'message_bubble/swipe_to_reply_detector.dart';

export 'message_bubble/messenger_default_message_content.dart' show MessengerDefaultMessageContent;
export 'message_bubble/messenger_voice_player.dart' show MessengerVoicePlayer;

class MessengerMessageBubble extends StatefulWidget {
  const MessengerMessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    this.currentUserId,
    this.canDelete = false,
    this.onReact,
    this.onRemoveReaction,
    this.onDelete,
    this.canEdit = false,
    this.onEdit,
    this.onMarkSeen,
    this.enableReactions = true,
    this.reactionOptions = const ['👍', '❤️', '😂', '😮', '😢', '🙏'],
    this.deleteActionIcon = Icons.delete_outline,
    this.deleteActionTextStyle = const TextStyle(
      color: Color(0xFFDC2626),
      fontSize: 16,
    ),
    this.onSwipeToReply,
    this.attachmentCaptionTextStyle,
    this.packageDialogTheme,
    this.showDeliveryStatus = true,
    this.onRetryUpload,
    this.contentBuilders,
    this.avatarBuilder,
  });

  final MessengerChatMessage message;
  final bool isMine;
  final String? currentUserId;
  final bool canDelete;
  final ValueChanged<String>? onReact;
  final Future<void> Function(String messageId, String reactionType)?
      onRemoveReaction;
  final FutureOr<void> Function()? onDelete;

  /// When set with [canEdit], long-press shows an "Edit message" action (text only).
  final VoidCallback? onEdit;
  final bool canEdit;
  final VoidCallback? onMarkSeen;
  final bool enableReactions;
  final List<String> reactionOptions;
  final IconData deleteActionIcon;
  final TextStyle deleteActionTextStyle;
  final ValueChanged<MessengerChatMessage>? onSwipeToReply;

  /// Merged onto the default caption style under attachment payloads (image,
  /// video, file, voice). Omitted fields keep theme-derived defaults.
  final TextStyle? attachmentCaptionTextStyle;

  /// Merged with [Theme.of] for package dialogs opened from this bubble
  /// (e.g. image preview). See [MessengerChatShell.packageDialogTheme].
  final ThemeData? packageDialogTheme;
  final bool showDeliveryStatus;
  final VoidCallback? onRetryUpload;
  final MessengerMessageContentBuilders? contentBuilders;
  final MessengerMessageAvatarBuilder? avatarBuilder;

  @override
  State<MessengerMessageBubble> createState() => _MessengerMessageBubbleState();
}

class _MessengerMessageBubbleState extends State<MessengerMessageBubble> {
  bool _messageActionsSheetOpen = false;
  bool _messageSheetClosingOnce = false;

  @override
  Widget build(BuildContext context) {
    final theme = MessengerTheme.of(context);
    final bubbleColor = widget.isMine ? theme.bubbleMine : theme.bubbleOther;
    final textColor =
        widget.isMine ? theme.bubbleMineText : theme.bubbleOtherText;
    final timeColor =
        widget.isMine ? theme.bubbleMineTime : theme.bubbleOtherTime;
    final attachmentCaptionStyle = mergedAttachmentCaptionStyle(
      textColor: textColor,
      override: widget.attachmentCaptionTextStyle,
    );
    return Semantics(
      container: true,
      label: 'Message from ${widget.message.senderLabel}',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment:
              widget.isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!widget.isMine) ...[
              widget.avatarBuilder?.call(
                    context,
                    MessengerMessageAvatarData(
                      message: widget.message,
                      label: _initials(widget.message.senderLabel),
                      imageUrl: widget.message.senderAvatarUrl,
                      size: 26,
                      compact: true,
                    ),
                  ) ??
                  MessengerAvatar(
                    label: _initials(widget.message.senderLabel),
                    imageUrl: widget.message.senderAvatarUrl,
                    size: 26,
                    compact: true,
                  ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: SwipeToReplyDetector(
                enabled: widget.onSwipeToReply != null &&
                    !widget.message.isUploading &&
                    !widget.message.isDeleted,
                isMine: widget.isMine,
                onCommit: widget.onSwipeToReply == null
                    ? null
                    : () => widget.onSwipeToReply!(widget.message),
                child: GestureDetector(
                  onLongPress: () => _showMessageActionsSheet(context),
                  child: Column(
                    crossAxisAlignment: widget.isMine
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Container(
                        constraints: BoxConstraints(
                          maxWidth: _maxBubbleWidth(context),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: bubbleColor,
                          borderRadius: BorderRadius.circular(18),
                          border: widget.isMine
                              ? Border.all(color: theme.border)
                              : null,
                        ),
                        child: IntrinsicWidth(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (widget.message.quotedReply != null) ...[
                                BubbleQuotedReply(
                                  quote: widget.message.quotedReply!,
                                  textColor: textColor,
                                  mutedColor: timeColor,
                                  accentColor: theme.primary,
                                  maxTextWidth: _maxBubbleWidth(context) - 56,
                                ),
                                const SizedBox(height: 8),
                              ],
                              Align(
                                alignment: widget.isMine
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: _buildMessageContent(
                                  context,
                                  textColor: textColor,
                                  mutedColor: timeColor,
                                  attachmentCaptionStyle:
                                      attachmentCaptionStyle,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Align(
                                alignment: widget.isMine
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      DateFormat('h:mm a').format(
                                          widget.message.createdAt.toLocal()),
                                      style: TextStyle(
                                        color: timeColor,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    if (widget.isMine &&
                                        widget.showDeliveryStatus) ...[
                                      const SizedBox(width: 4),
                                      DeliveryTick(
                                        status: widget.message.deliveryStatus,
                                        bubbleColor: bubbleColor,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (widget.message.isUploading ||
                                  widget.message.uploadProgress != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: SizedBox(
                                    width: 220,
                                    child: LinearProgressIndicator(
                                      minHeight: 3,
                                      value: widget.message.uploadProgress,
                                      backgroundColor:
                                          timeColor.withValues(alpha: 0.2),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        timeColor,
                                      ),
                                    ),
                                  ),
                                ),
                              if (widget.message.isUploadFailed &&
                                  widget.isMine &&
                                  widget.onRetryUpload != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                      ),
                                      onPressed: widget.onRetryUpload,
                                      icon: Icon(
                                        Icons.refresh_rounded,
                                        size: 16,
                                        color: timeColor,
                                      ),
                                      label: Text(
                                        'Retry',
                                        style: TextStyle(
                                          color: timeColor,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (widget.message.reactions.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          children: widget.message.reactions.map(
                            (reaction) {
                              final canRemove =
                                  widget.onRemoveReaction != null &&
                                      widget.currentUserId != null &&
                                      reaction.userId == widget.currentUserId;
                              final chip = Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.reactionBackground,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: theme.reactionBorder,
                                  ),
                                ),
                                child: Text(
                                  reaction.reactionType,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              );
                              if (!canRemove) {
                                return chip;
                              }
                              return Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => widget.onRemoveReaction!(
                                    widget.message.id,
                                    reaction.reactionType,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  child: chip,
                                ),
                              );
                            },
                          ).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageContent(
    BuildContext context, {
    required Color textColor,
    required Color mutedColor,
    required TextStyle attachmentCaptionStyle,
  }) {
    final message = widget.message;
    final contentKind = messengerResolveMessageContentKind(message);
    final data = MessengerMessageContentData(
      message: message,
      isMine: widget.isMine,
      contentKind: contentKind,
      textColor: textColor,
      mutedColor: mutedColor,
      attachmentCaptionStyle: attachmentCaptionStyle,
      packageDialogTheme: widget.packageDialogTheme,
      onRetryUpload: widget.onRetryUpload,
      openImageGallery: (urls, initialIndex) {
        MessengerDefaultMessageContent.openImageGallery(
          context,
          urls: urls,
          initialIndex: initialIndex,
          packageDialogTheme: widget.packageDialogTheme,
        );
      },
      openFilePreview: ({
        required String source,
        String? fileName,
        String? mimeType,
      }) {
        MessengerDefaultMessageContent.openFilePreview(
          context,
          source: source,
          fileName: fileName,
          mimeType: mimeType,
          packageDialogTheme: widget.packageDialogTheme,
        );
      },
    );
    final customBuilder = widget.contentBuilders?.builderForKind(contentKind);
    if (customBuilder != null) {
      return customBuilder(context, data);
    }
    return MessengerDefaultMessageContent(
      message: message,
      textColor: textColor,
      mutedColor: mutedColor,
      attachmentCaptionStyle: attachmentCaptionStyle,
      packageDialogTheme: widget.packageDialogTheme,
    );
  }

  Future<void> _showMessageActionsSheet(BuildContext context) async {
    final canReact = !widget.message.isDeleted &&
        widget.enableReactions &&
        widget.onReact != null;
    final canDelete = widget.canDelete && widget.onDelete != null;
    final canEdit =
        widget.canEdit && widget.onEdit != null && !widget.message.isDeleted;
    final hasAnyAction = canReact || canDelete || canEdit;
    if (!hasAnyAction) {
      return;
    }
    _dismissKeyboardFocus();

    final hostBottomObstacle = MessengerHostChrome.bottomObstacleOf(context);

    MessengerHostChrome.setHostModalSheetVisible(context, true);
    try {
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        builder: (sheetContext) => Padding(
          padding: EdgeInsets.only(bottom: hostBottomObstacle),
          child: SafeArea(
            top: false,
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (canReact) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 12, right: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: widget.reactionOptions
                          .map(
                            (reaction) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () {
                                    Navigator.of(sheetContext).pop();
                                    widget.onReact?.call(reaction);
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      reaction,
                                      style: const TextStyle(fontSize: 24),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ),
                ),
              ),
            ],
            if (canEdit)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    widget.onEdit?.call();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 22,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Edit message',
                          style: widget.deleteActionTextStyle.merge(
                            TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (canDelete)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await _confirmAndDeleteMessage();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          widget.deleteActionIcon,
                          size: 22,
                          color: widget.deleteActionTextStyle.color ??
                              const Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Delete message',
                          style: widget.deleteActionTextStyle,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
          ),
        ),
      );
    } finally {
      if (context.mounted) {
        MessengerHostChrome.setHostModalSheetVisible(context, false);
      }
    }
  }

  void _dismissKeyboardFocus() {
    final currentFocus = FocusManager.instance.primaryFocus;
    if (currentFocus != null && currentFocus.hasFocus) {
      currentFocus.unfocus();
    }
  }

  Future<void> _confirmAndDeleteMessage() async {
    _dismissKeyboardFocus();
    final didDelete = await showDialog<bool>(
          context: context,
          useRootNavigator: true,
          builder: (dialogContext) => wrapMessengerPackageDialogTheme(
            ambientContext: context,
            packageDialogTheme: widget.packageDialogTheme,
            child: MessengerDeleteMessageDialog(
              onDeleteConfirmed: () async {
                await Future<void>.sync(() => widget.onDelete?.call());
              },
            ),
          ),
        ) ??
        false;
    if (!didDelete || !mounted) {
      return;
    }
  }

  double _maxBubbleWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= 0) {
      return 320;
    }
    return width * 0.72 > 420 ? 420 : width * 0.72;
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) {
      return 'U';
    }
    final first = parts.first.isNotEmpty ? parts.first[0] : 'U';
    final second = parts.length > 1 && parts[1].isNotEmpty
        ? parts[1][0]
        : (parts.first.length > 1 ? parts.first[1] : '');
    return '$first$second'.toUpperCase();
  }
}


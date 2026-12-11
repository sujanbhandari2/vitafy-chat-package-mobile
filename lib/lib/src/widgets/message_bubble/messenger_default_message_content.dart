import 'package:flutter/material.dart';

import '../../media/messenger_cached_image.dart';
import '../../media/messenger_media_cache_scope.dart';
import '../../models/messenger_message.dart';
import '../../models/messenger_message_attachment.dart';
import '../../theme/messenger_theme.dart';
import '../../utils/messenger_media_url.dart';
import '../messenger_document_preview_dialog.dart';
import 'image_lightbox.dart';
import 'messenger_voice_player.dart';
import 'messenger_voice_transcription.dart';
import 'messenger_voice_transcription_scope.dart';

class MessengerDefaultMessageContent extends StatelessWidget {
  const MessengerDefaultMessageContent({
    super.key,
    required this.message,
    required this.textColor,
    required this.mutedColor,
    required this.attachmentCaptionStyle,
    this.packageDialogTheme,
  });

  final MessengerChatMessage message;
  final Color textColor;
  final Color mutedColor;
  final TextStyle attachmentCaptionStyle;
  final ThemeData? packageDialogTheme;

  Widget _attachmentCaptionIfAny() {
    final cap = message.caption?.trim() ?? '';
    if (cap.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(cap, style: attachmentCaptionStyle),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (message.isDeleted) {
      return Text(
        'Message deleted',
        style: TextStyle(
          fontSize: 14,
          color: textColor.withValues(alpha: 0.85),
          fontStyle: FontStyle.italic,
        ),
      );
    }

    if (message.isUploading) {
      return Text(
        'Uploading...',
        style: TextStyle(
          fontSize: 14,
          color: textColor.withValues(alpha: 0.9),
          fontWeight: FontWeight.w600,
        ),
      );
    }

    if (message.attachments.isNotEmpty) {
      return _buildAttachmentsPayload(context);
    }

    if (message.type == MessengerMessageType.image) {
      return GestureDetector(
        onTap: () => _openImageGallery(
          context,
          urls: [message.content],
          initialIndex: 0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cachedImage(
              context,
              message.content,
              width: 220,
              height: 220,
              mutedColor: mutedColor,
            ),
            _attachmentCaptionIfAny(),
          ],
        ),
      );
    }

    if (message.type == MessengerMessageType.video) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MediaAssetTile(
            icon: Icons.videocam_rounded,
            label: labelForContent(message.content, fallback: 'Video'),
            textColor: textColor,
            mutedColor: mutedColor,
          ),
          _attachmentCaptionIfAny(),
        ],
      );
    }

    if (message.type == MessengerMessageType.file) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MediaAssetTile(
            icon: Icons.insert_drive_file_rounded,
            label: labelForContent(message.content, fallback: 'File'),
            textColor: textColor,
            mutedColor: mutedColor,
            onTap: () => _openFilePreview(
              context,
              source: message.content,
              fileName: labelForContent(message.content, fallback: 'File'),
            ),
          ),
          _attachmentCaptionIfAny(),
        ],
      );
    }

    if (message.type == MessengerMessageType.voice) {
      final uri = Uri.tryParse(message.content);
      final isNetwork =
          uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _voiceWithOptionalTranscription(
            context,
            source: message.content,
            preferDeviceFile: !isNetwork,
          ),
          _attachmentCaptionIfAny(),
        ],
      );
    }

    return Text(
      message.content,
      style: TextStyle(fontSize: 14.5, color: textColor, height: 1.28),
    );
  }

  Widget _buildAttachmentsPayload(BuildContext context) {
    final attachments = message.attachments;
    final nonAudio = attachments
        .where((a) => a.kind != MessengerMessageAttachmentKind.voice)
        .toList(growable: false);
    final audio = attachments
        .where((a) => a.kind == MessengerMessageAttachmentKind.voice)
        .toList(growable: false);
    final imageOnly = nonAudio.isNotEmpty &&
        nonAudio.every((a) => a.kind == MessengerMessageAttachmentKind.image);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (imageOnly && nonAudio.length > 1)
          MessageImageStack(
            images: nonAudio,
            buildImage: (url, {showLoader = true}) => _cachedImage(
              context,
              url,
              width: 200,
              height: 168,
              mutedColor: mutedColor,
              showLoader: showLoader,
            ),
            onOpen: (index) => _openImageGallery(
              context,
              urls: nonAudio.map((a) => a.url).toList(growable: false),
              initialIndex: index,
            ),
          )
        else if (imageOnly && nonAudio.length == 1)
          GestureDetector(
            onTap: () => _openImageGallery(
              context,
              urls: [nonAudio.first.url],
              initialIndex: 0,
            ),
            child: _cachedImage(
              context,
              nonAudio.first.url,
              width: 220,
              height: 220,
              mutedColor: mutedColor,
            ),
          )
        else ...[
          for (final att in nonAudio) _buildSingleAttachment(context, att),
        ],
        if (audio.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: nonAudio.isNotEmpty ? 8 : 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final att in audio) ...[
                  _buildVoiceAttachment(context, att),
                  if (att != audio.last) const SizedBox(height: 6),
                ],
              ],
            ),
          ),
        _attachmentCaptionIfAny(),
      ],
    );
  }

  Widget _buildSingleAttachment(
    BuildContext context,
    MessengerMessageAttachment att,
  ) {
    switch (att.kind) {
      case MessengerMessageAttachmentKind.image:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: GestureDetector(
            onTap: () => _openImageGallery(
              context,
              urls: [att.url],
              initialIndex: 0,
            ),
            child: _cachedImage(
              context,
              att.url,
              width: 220,
              height: 220,
              mutedColor: mutedColor,
            ),
          ),
        );
      case MessengerMessageAttachmentKind.video:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: MediaAssetTile(
            icon: Icons.videocam_rounded,
            label: att.fileName ?? labelForContent(att.url, fallback: 'Video'),
            textColor: textColor,
            mutedColor: mutedColor,
          ),
        );
      case MessengerMessageAttachmentKind.file:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: MediaAssetTile(
            icon: Icons.insert_drive_file_rounded,
            label: att.fileName ?? labelForContent(att.url, fallback: 'File'),
            textColor: textColor,
            mutedColor: mutedColor,
            onTap: () => _openFilePreview(
              context,
              source: att.url,
              fileName: att.fileName,
              mimeType: att.mimeType,
            ),
          ),
        );
      case MessengerMessageAttachmentKind.voice:
        return _buildVoiceAttachment(context, att);
    }
  }

  Widget _buildVoiceAttachment(
    BuildContext context,
    MessengerMessageAttachment att,
  ) {
    return _voiceWithOptionalTranscription(
      context,
      source: att.url,
      preferDeviceFile: !_isNetworkUrl(att.url),
    );
  }

  Widget _voiceWithOptionalTranscription(
    BuildContext context, {
    required String source,
    required bool preferDeviceFile,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MessengerVoicePlayer(
          source: source,
          preferDeviceFile: preferDeviceFile,
          iconColor: textColor,
          waveformActiveColor: textColor,
          waveformInactiveColor: textColor.withValues(alpha: 0.35),
        ),
        if (_shouldShowVoiceTranscription(context))
          MessengerVoiceTranscription(
            messageId: message.id,
            initialTranscribedMessage: message.transcribedMessage,
            textColor: textColor,
            mutedColor: mutedColor,
          ),
      ],
    );
  }

  bool _shouldShowVoiceTranscription(BuildContext context) {
    final scope = MessengerVoiceTranscriptionScope.maybeOf(context);
    if (scope == null || !scope.enabled) {
      return false;
    }
    final hasFetcher = scope.fetcher != null;
    final seeded = message.transcribedMessage?.trim();
    final hasSeeded = seeded != null && seeded.isNotEmpty;
    return hasFetcher || hasSeeded;
  }

  Widget _cachedImage(
    BuildContext context,
    String source, {
    required double width,
    required double height,
    required Color mutedColor,
    bool showLoader = true,
  }) {
    final theme = MessengerTheme.of(context);
    return MessengerCachedImage(
      source: source,
      width: width,
      height: height,
      placeholderColor: theme.mediaPlaceholderBackground ??
          mutedColor.withValues(alpha: 0.15),
      loaderColor: theme.mediaLoaderColor ?? mutedColor,
      showLoader: showLoader,
    );
  }

  bool _isNetworkUrl(String url) => messengerMediaSourceIsNetwork(url);

  void _openFilePreview(
    BuildContext context, {
    required String source,
    String? fileName,
    String? mimeType,
  }) {
    openFilePreview(
      context,
      source: source,
      fileName: fileName,
      mimeType: mimeType,
      packageDialogTheme: packageDialogTheme,
    );
  }

  void _openImageGallery(
    BuildContext context, {
    required List<String> urls,
    required int initialIndex,
  }) {
    MessengerDefaultMessageContent.openImageGallery(
      context,
      urls: urls,
      initialIndex: initialIndex,
      packageDialogTheme: packageDialogTheme,
    );
  }

  /// Opens the package image lightbox. Usable from custom content builders.
  static void openImageGallery(
    BuildContext context, {
    required List<String> urls,
    required int initialIndex,
    ThemeData? packageDialogTheme,
  }) {
    final sources =
        urls.map((u) => u.trim()).where((u) => u.isNotEmpty).toList();
    if (sources.isEmpty) {
      return;
    }
    final start = initialIndex.clamp(0, sources.length - 1);
    final cacheScope = MessengerMediaCacheScope.maybeOf(context);
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (dialogContext) {
        final lightbox = MessengerImageLightbox(
          sources: sources,
          initialIndex: start,
        );
        final themed = wrapMessengerPackageDialogTheme(
          ambientContext: context,
          packageDialogTheme: packageDialogTheme,
          child: lightbox,
        );
        if (cacheScope == null) {
          return themed;
        }
        return MessengerMediaCacheScope(
          cache: cacheScope.cache,
          staticHeaders: cacheScope.staticHeaders,
          headersForUrl: cacheScope.headersForUrl,
          mediaBaseOrigin: cacheScope.mediaBaseOrigin,
          child: themed,
        );
      },
    );
  }

  /// Opens the package document preview dialog. Usable from custom builders.
  static void openFilePreview(
    BuildContext context, {
    required String source,
    String? fileName,
    String? mimeType,
    ThemeData? packageDialogTheme,
  }) {
    openMessengerDocumentPreview(
      context,
      source: source,
      fileName: fileName,
      mimeType: mimeType,
      packageDialogTheme: packageDialogTheme,
    );
  }
}

class MessageImageStack extends StatelessWidget {
  const MessageImageStack({
    super.key,
    required this.images,
    required this.buildImage,
    required this.onOpen,
  });

  final List<MessengerMessageAttachment> images;
  final Widget Function(String url, {bool showLoader}) buildImage;
  final void Function(int index) onOpen;

  @override
  Widget build(BuildContext context) {
    final top3 = images.take(3).toList(growable: false);
    final extra = images.length - top3.length;

    return Semantics(
      button: true,
      label: 'Open ${images.length} images',
      child: GestureDetector(
        onTap: () => onOpen(0),
        child: SizedBox(
          width: 248,
          height: 220,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              for (var i = top3.length - 1; i >= 0; i--)
                _stackedImage(top3[i].url, i, showLoader: i == 0),
              if (extra > 0)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '+$extra',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stackedImage(String url, int index, {required bool showLoader}) {
    final yOffset = index * 3.0;
    final rotate = index == 0 ? 0.0 : (index.isOdd ? -0.035 : 0.035);
    final xOffset = index == 0 ? 0.0 : (index.isOdd ? -5.0 : 5.0);

    return Transform.translate(
      offset: Offset(xOffset, yOffset),
      child: Transform.rotate(
        angle: rotate,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x330F172A)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: buildImage(url, showLoader: showLoader),
          ),
        ),
      ),
    );
  }
}
class MediaAssetTile extends StatelessWidget {
  const MediaAssetTile({
    super.key,
    required this.icon,
    required this.label,
    required this.textColor,
    required this.mutedColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color textColor;
  final Color mutedColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      constraints: const BoxConstraints(minWidth: 160),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: mutedColor.withValues(alpha: 0.14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: textColor),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: textColor.withValues(alpha: 0.92),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) {
      return tile;
    }
    return Semantics(
      button: true,
      label: 'Open $label',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: tile,
      ),
    );
  }
}

/// [TextStyle.merge] returns [other] unchanged when [other.inherit] is false,
/// which drops bubble defaults such as [color]. Normalize so host overrides
/// layer on the themed base instead of replacing it.
TextStyle mergedAttachmentCaptionStyle({
  required Color textColor,
  TextStyle? override,
}) {
  // Keep the caption's color identical to the bubble's body text so a caption
  // sent alongside an attachment doesn't look faded compared to a plain
  // text-only message.
  final base = TextStyle(
    fontSize: 13,
    color: textColor,
    height: 1.25,
  );
  if (override == null) {
    return base;
  }
  final o = override.inherit ? override : override.copyWith(inherit: true);
  return base.merge(o);
}

String labelForContent(String content, {required String fallback}) {
  final trimmed = content.trim();
  if (trimmed.isEmpty) {
    return fallback;
  }
  final uri = Uri.tryParse(trimmed);
  if (uri == null) {
    return fallback;
  }
  if (uri.pathSegments.isNotEmpty) {
    return uri.pathSegments.last;
  }
  return fallback;
}

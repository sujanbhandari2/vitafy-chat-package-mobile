import 'dart:async';

import 'package:flutter/material.dart';

import '../../media/messenger_cached_image.dart';
import '../../media/messenger_document_preview_kind.dart';
import '../../media/messenger_media_download.dart';
import '../messenger_preview_chrome.dart';

/// Full-screen viewer for one or more images (swipe / arrow navigation).
class MessengerImageLightbox extends StatefulWidget {
  const MessengerImageLightbox({
    super.key,
    required this.sources,
    required this.initialIndex,
  });

  final List<String> sources;
  final int initialIndex;

  @override
  State<MessengerImageLightbox> createState() =>
      MessengerImageLightboxState();
}

class MessengerImageLightboxState extends State<MessengerImageLightbox> {
  late final PageController _pageController;
  late int _index;
  bool _downloadInProgress = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _pageController = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final next = (_index + delta).clamp(0, widget.sources.length - 1);
    if (next == _index) {
      return;
    }
    _pageController.animateToPage(
      next,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _downloadCurrentImage(BuildContext context) async {
    if (_downloadInProgress) {
      return;
    }
    setState(() => _downloadInProgress = true);
    try {
      final source = widget.sources[_index];
      final result = await messengerDownloadMedia(
        context: context,
        source: source,
        fileName: messengerMediaDownloadFileName(source: source),
      );
      if (!mounted) {
        return;
      }
      if (result.success) {
        showMessengerPreviewSnackBar(
          context,
          result.message ?? 'Download complete',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _downloadInProgress = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasMany = widget.sources.length > 1;
    final size = MediaQuery.sizeOf(context);

    final currentSource = widget.sources[_index];
    final title = messengerMediaDownloadFileName(source: currentSource);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: MessengerPreviewChrome(
              title: title,
              isDownloading: _downloadInProgress,
              onClose: () => Navigator.of(context).pop(),
              onDownload: () => unawaited(_downloadCurrentImage(context)),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(top: 56),
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: widget.sources.length,
                  onPageChanged: (page) => setState(() => _index = page),
                  itemBuilder: (context, pageIndex) {
                    return Center(
                      child: GestureDetector(
                        onTap: () {},
                        child: InteractiveViewer(
                          minScale: 0.8,
                          maxScale: 4.0,
                          child: MessengerCachedImage(
                            source: widget.sources[pageIndex],
                            width: size.width,
                            height: size.height,
                            containFit: true,
                            borderRadius: BorderRadius.zero,
                            placeholderColor: Colors.white12,
                            loaderColor: Colors.white70,
                            loaderStrokeWidth: 3,
                            errorMessage: 'Unable to load image',
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          if (hasMany) ...[
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: LightboxNavButton(
                  icon: Icons.chevron_left_rounded,
                  enabled: _index > 0,
                  onPressed: () => _go(-1),
                  tooltip: 'Previous image',
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: LightboxNavButton(
                  icon: Icons.chevron_right_rounded,
                  enabled: _index < widget.sources.length - 1,
                  onPressed: () => _go(1),
                  tooltip: 'Next image',
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 24,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_index + 1}/${widget.sources.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class LightboxNavButton extends StatelessWidget {
  const LightboxNavButton({
    super.key,
    required this.icon,
    required this.enabled,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: enabled ? onPressed : null,
        icon: Icon(icon, color: Colors.white, size: 32),
        tooltip: tooltip,
      ),
    );
  }
}

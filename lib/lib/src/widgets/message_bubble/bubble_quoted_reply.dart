import 'package:flutter/material.dart';

import '../../models/messenger_message.dart';

class BubbleQuotedReply extends StatelessWidget {
  const BubbleQuotedReply({
    super.key,
    required this.quote,
    required this.textColor,
    required this.mutedColor,
    required this.accentColor,
    required this.maxTextWidth,
  });

  final MessengerQuotedMessage quote;
  final Color textColor;
  final Color mutedColor;
  final Color accentColor;

  /// Caps quote text lines so [IntrinsicWidth] can shrink-wrap short previews.
  final double maxTextWidth;

  @override
  Widget build(BuildContext context) {
    final thumb = _maybeThumbUrl();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 3,
          height: 40,
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        if (thumb != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.network(
              thumb,
              width: 32,
              height: 32,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(
                width: 32,
                height: 32,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxTextWidth > 40 ? maxTextWidth : 40,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                quote.senderLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: textColor.withValues(alpha: 0.92),
                ),
              ),
              Text(
                quote.preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: mutedColor,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String? _maybeThumbUrl() {
    if (quote.messageType != MessengerMessageType.image) {
      return null;
    }
    final u = quote.preview.trim();
    final uri = Uri.tryParse(u);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        u.isNotEmpty) {
      return u;
    }
    return null;
  }
}

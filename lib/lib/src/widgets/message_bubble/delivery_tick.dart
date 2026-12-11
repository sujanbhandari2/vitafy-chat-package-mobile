import 'package:flutter/material.dart';

import '../../models/messenger_message.dart';
import '../../theme/messenger_theme.dart';

class DeliveryTick extends StatelessWidget {
  const DeliveryTick({
    super.key,
    required this.status,
    required this.bubbleColor,
  });

  final MessengerDeliveryStatus status;
  final Color bubbleColor;

  static const double _chipSize = 20;
  static const double _iconSize = 16;

  @override
  Widget build(BuildContext context) {
    final theme = MessengerTheme.of(context);
    if (status == MessengerDeliveryStatus.none) {
      return const SizedBox.shrink();
    }

    final icon =
        status == MessengerDeliveryStatus.sent ? Icons.done : Icons.done_all;
    final iconColor = status == MessengerDeliveryStatus.seen
        ? theme.primary
        : theme.mutedText;

    // White chip on dark outgoing bubbles so blue "seen" ticks stay visible.
    final onDarkBubble = bubbleColor.computeLuminance() < 0.45;
    final chipFill = onDarkBubble ? Colors.white : theme.surface;
    final chipBorder = onDarkBubble
        ? null
        : Border.all(color: theme.border.withValues(alpha: 0.7));

    return Semantics(
      label: _semanticsLabel(status),
      child: Container(
        width: _chipSize,
        height: _chipSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: chipFill,
          shape: BoxShape.circle,
          border: chipBorder,
        ),
        child: Icon(icon, size: _iconSize, color: iconColor),
      ),
    );
  }

  static String _semanticsLabel(MessengerDeliveryStatus status) {
    switch (status) {
      case MessengerDeliveryStatus.none:
        return '';
      case MessengerDeliveryStatus.sent:
        return 'Message sent';
      case MessengerDeliveryStatus.delivered:
        return 'Message delivered';
      case MessengerDeliveryStatus.seen:
        return 'Message seen';
    }
  }
}

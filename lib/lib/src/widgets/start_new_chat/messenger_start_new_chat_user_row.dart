import 'package:flutter/material.dart';

import '../../models/messenger_user.dart';
import '../../theme/messenger_theme.dart';
import '../messenger_avatar.dart';
import '../messenger_conversation_list_item.dart';

/// Default user row for [MessengerStartNewChatPicker].
class MessengerStartNewChatUserRow extends StatelessWidget {
  const MessengerStartNewChatUserRow({
    super.key,
    required this.user,
    required this.isOpening,
    required this.onTap,
    this.isSelectable = false,
    this.isSelected = false,
  });

  final MessengerUser user;
  final bool isOpening;
  final VoidCallback onTap;
  final bool isSelectable;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = MessengerTheme.of(context);
    final role = user.roleLabel.trim();
    final email = user.email.trim();

    return InkWell(
      onTap: isOpening ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            MessengerAvatar(
              label: conversationListItemInitials(user.username),
              imageUrl: user.avatarUrl,
              compact: true,
              size: 36,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversationListItemDisplayName(user.username),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: theme.bubbleOtherText,
                          ),
                        ),
                      ),
                      if (role.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        MessengerConversationListRoleChip(
                          label: role,
                          compact: true,
                        ),
                      ],
                    ],
                  ),
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.subtleText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isOpening)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else if (isSelectable)
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                size: 22,
                color: isSelected ? theme.primary : theme.mutedText,
              ),
          ],
        ),
      ),
    );
  }
}
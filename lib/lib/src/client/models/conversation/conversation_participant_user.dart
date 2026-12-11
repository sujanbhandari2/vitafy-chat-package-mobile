import '../app_role.dart';
import '../internal/json_helpers.dart';

class ConversationParticipantUser {
  const ConversationParticipantUser({
    required this.id,
    required this.username,
    required this.role,
    this.externalUserRole,
    this.externalUserId,
    this.email,
    this.avatarUrl,
    this.status,
    this.isOnline = false,
  });

  final String id;
  final String username;
  final AppRole role;

  /// Raw host role from the API (`externalUserRole`), preserved for display.
  /// Prefer this over [role].label when showing badges — [parseRole] collapses
  /// many Vitafy roles into three enum values.
  final String? externalUserRole;

  /// Host platform id (`externalUserId` / `providerUserId`).
  ///
  /// Conversation create responses often omit the associated-user preview link.
  /// This id joins the chat participant back to that directory photo.
  final String? externalUserId;
  final String? email;
  final String? avatarUrl;
  final String? status;
  final bool isOnline;

  factory ConversationParticipantUser.fromJson(Map<String, dynamic> json) {
    // Prefer externalUserRole. Do not treat conversation membership `role`
    // (MEMBER/OWNER) as the user's tenant role.
    final rawExternalRole = chatFirstNonEmpty(
      json,
      const ['externalUserRole', 'external_user_role'],
    );
    final fallbackRole = chatFirstNonEmpty(json, const ['role']);
    final effectiveRawRole = rawExternalRole ??
        (fallbackRole != null &&
                !parseRoleIgnoresMembershipLabel(fallbackRole)
            ? fallbackRole
            : null);
    final idStr =
        chatFirstNonEmpty(json, const ['id', 'chatUserId', 'chat_user_id'])
                ?.trim() ??
            '';
    final label = _participantLabelFromJson(json, idStr);
    return ConversationParticipantUser(
      id: idStr,
      username: label,
      role: effectiveRawRole == null
          ? AppRole.client
          : parseRole(effectiveRawRole),
      externalUserRole: effectiveRawRole,
      externalUserId: chatFirstNonEmpty(
        json,
        const [
          'externalUserId',
          'external_user_id',
          'providerUserId',
          'provider_user_id',
        ],
      ),
      email: chatFirstNonEmpty(json, const ['email']),
      avatarUrl: chatFirstNonEmpty(
        json,
        const [
          'profilePreviewLink',
          'profile_preview_link',
          'avatarUrl',
          'avatar_url',
          'profile',
          'profilePicture',
          'profile_picture',
        ],
      ),
      status: chatFirstNonEmpty(json, const ['status']),
      isOnline:
          json['isOnline'] as bool? ?? json['is_online'] as bool? ?? false,
    );
  }
}

String _participantLabelFromJson(Map<String, dynamic> json, String idStr) {
  final fromFields = chatFirstNonEmpty(json, const [
    'name',
    'username',
    'displayName',
    'display_name',
    'email',
    'externalUserId',
    'external_user_id',
    'providerUserId',
    'provider_user_id',
  ]);
  if (fromFields != null) {
    return fromFields;
  }
  if (idStr.trim().isNotEmpty) {
    return 'User $idStr';
  }
  return 'User';
}
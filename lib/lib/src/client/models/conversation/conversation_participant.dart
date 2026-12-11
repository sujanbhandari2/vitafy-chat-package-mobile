import 'conversation_participant_user.dart';

class ConversationParticipant {
  const ConversationParticipant({
    required this.id,
    required this.userId,
    required this.conversationId,
    required this.user,
  });

  final String id;
  final String userId;
  final String conversationId;
  final ConversationParticipantUser user;

  factory ConversationParticipant.fromJson(Map<String, dynamic> json) {
    final rawUser = json['chatUser'] ?? json['user'];
    final userMap = Map<String, dynamic>.from(
      rawUser as Map? ?? const <String, dynamic>{},
    );
    // Many APIs omit `id` on nested `chatUser` but send `chatUserId` on the
    // participant row — needed for stable user ids (e.g. UI peer deduplication).
    final participantChatUserId = json['chatUserId']?.toString().trim() ??
        json['userId']?.toString().trim() ??
        '';
    final nestedId = userMap['id']?.toString().trim() ?? '';
    if (nestedId.isEmpty && participantChatUserId.isNotEmpty) {
      userMap['id'] = participantChatUserId;
    }

    // Promote participant-level profile fields when nested chatUser omits them.
    for (final key in const [
      'profilePreviewLink',
      'profile_preview_link',
      'avatarUrl',
      'avatar_url',
      'profile',
      'profilePicture',
      'profile_picture',
      'externalUserId',
      'external_user_id',
      'email',
    ]) {
      final nested = userMap[key];
      final nestedEmpty = nested == null || nested.toString().trim().isEmpty;
      if (!nestedEmpty) {
        continue;
      }
      final fromParticipant = json[key];
      if (fromParticipant != null &&
          fromParticipant.toString().trim().isNotEmpty) {
        userMap[key] = fromParticipant;
      }
    }

    return ConversationParticipant(
      id: json['id']?.toString() ?? '',
      userId:
          json['userId']?.toString() ?? json['chatUserId']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      user: ConversationParticipantUser.fromJson(userMap),
    );
  }
}
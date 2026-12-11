import '../models/chat_message.dart';
import 'chat_presence_event.dart';
import 'chat_typing_event.dart';
import 'conversation_created_event.dart';
import 'conversation_message_event.dart';
import 'message_edited_event.dart';
import 'removed_reaction_event.dart';
import 'unread_count_updated_event.dart';
import 'user_badge_updated_event.dart';

enum ChatSocketEventType {
  connected,
  disconnected,
  error,
  messageReceived,
  messageReacted,
  reactionRemoved,
  messageDelivered,
  messageRead,
  messageDeleted,
  messageEdited,
  conversationCreated,
  conversationMessage,
  unreadCountUpdated,
  userBadgeUpdated,
  userTyping,
  userStoppedTyping,
  userOnline,
  userOffline,
}

class ChatSocketEvent {
  const ChatSocketEvent({
    required this.type,
    this.message,
    this.reaction,
    this.removedReaction,
    this.delivered,
    this.receipt,
    this.deletedMessage,
    this.editedMessage,
    this.conversationCreated,
    this.conversationMessage,
    this.unreadCountUpdated,
    this.userBadgeUpdated,
    this.typing,
    this.presence,
    this.error,
  });

  final ChatSocketEventType type;
  final ChatMessage? message;
  final MessageReaction? reaction;
  final RemovedReactionEvent? removedReaction;
  final DeliveredReceipt? delivered;
  final ReadReceipt? receipt;
  final DeletedMessageEvent? deletedMessage;
  final MessageEditedEvent? editedMessage;
  final ConversationCreatedEvent? conversationCreated;
  final ConversationMessageEvent? conversationMessage;
  final UnreadCountUpdatedEvent? unreadCountUpdated;
  final UserBadgeUpdatedEvent? userBadgeUpdated;
  final ChatTypingEvent? typing;
  final ChatPresenceEvent? presence;
  final String? error;
}
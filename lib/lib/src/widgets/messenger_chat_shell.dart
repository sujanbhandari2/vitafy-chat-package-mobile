import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';

import '../client/chat_auth.dart';
import '../client/chat_client.dart';
import '../client/models/chat_message.dart';
import '../models/messenger_conversation.dart';
import '../models/messenger_group_create_request.dart';
import '../models/messenger_inbox_people.dart';
import '../models/messenger_message.dart';
import '../models/messenger_thread_fetch_loading_mode.dart';
import '../models/messenger_thread_loading_style.dart';
import '../models/messenger_thread_view_overrides.dart';
import '../models/messenger_user.dart';
import '../models/messenger_user_directory.dart';
import '../models/messenger_search_visibility.dart';
import '../models/messenger_start_new_chat.dart';
import '../models/messenger_attachment.dart';
import '../models/messenger_typing.dart';
import '../models/messenger_voice_transcription.dart';
import '../media/default_messenger_media_cache.dart';
import '../media/messenger_media_cache.dart';
import '../media/messenger_media_cache_scope.dart';
import '../theme/messenger_theme.dart';
import '../utils/messenger_thread_scroll.dart';
import 'message_bubble/messenger_voice_transcription_scope.dart';
import 'messenger_chat_thread.dart';
import 'messenger_conversation_list.dart';
import 'messenger_list_search_chrome.dart';
import 'messenger_suggested_directory_scope.dart';
import 'messenger_default_inline_loading.dart';
import 'messenger_media_send_orchestrator.dart';
import 'messenger_start_new_chat_controller.dart';
import 'messenger_host_chrome.dart';
import 'messenger_start_new_chat_picker.dart';
import 'shell/local_message_overlay.dart';
import 'shell/media_orchestrator_cache.dart';
import 'shell/outgoing_media_sender.dart';
import 'shell/pending_media_store.dart';
import 'shell/recording_controller.dart';
import 'shell/thread_image_prefetcher.dart';
part 'shell/shell_layout.part.dart';
part 'shell/shell_mobile_routing.part.dart';
part 'shell/shell_start_new_chat.part.dart';


String _messengerRemoteTypingKey(List<MessengerTypingUser> users) {
  if (users.isEmpty) {
    return '';
  }
  return users.map((user) => user.userId).join('\u0001');
}

String _messengerDeliveryStatusKey(List<MessengerChatMessage> messages) {
  final buffer = StringBuffer();
  for (final message in messages) {
    if (message.deliveryStatus == MessengerDeliveryStatus.none) {
      continue;
    }
    buffer
      ..write(message.id)
      ..write(':')
      ..write(message.deliveryStatus.name)
      ..write(';');
  }
  return buffer.toString();
}

class MessengerChatShell extends StatefulWidget {
  const MessengerChatShell({
    super.key,
    required this.currentUserId,
    this.currentPlatformUserId,
    required this.currentUserName,
    required this.conversations,
    required this.users,
    required this.selectedConversationId,
    required this.messages,
    required this.composerController,
    required this.messagesScrollController,
    required this.isSending,
    required this.isRecording,
    required this.onRefresh,
    this.enablePullToRefresh = true,
    this.isListPaneRefreshing = false,
    this.conversationListLoadingBuilder,
    this.suggestedPaneLoadingBuilder,
    required this.onLogout,
    required this.onSelectConversation,
    required this.onOpenDirectChat,
    this.onCreateGroupSelected,
    this.onCreateGroupRequested,
    this.isCreatingGroup = false,
    this.groupNameInputBehavior = MessengerGroupNameInputBehavior.hidden,
    this.groupNameFieldLabelText = 'Group name',
    this.groupNameFieldHintText = 'Enter a group name',
    this.groupNameRequiredErrorText = 'Enter a group name to continue.',
    this.groupMinSelectionCount = 1,
    this.defaultGroupNameWhenEmpty = 'Group',
    required this.onSend,
    required this.onPickImage,
    required this.onPickAudio,
    required this.onToggleRecording,
    this.onPickCamera,
    this.onPickDocument,
    this.onPickVideo,
    this.onReact,
    this.onRemoveReaction,
    this.onDelete,
    this.onMarkSeen,
    this.canDeleteMessage,
    this.onEditMessage,
    this.canEditMessage,
    this.searchVisibility = MessengerSearchVisibility.auto,
    this.conversationSearchController,
    this.searchThreshold = 10,
    this.searchHintText = 'Search',
    this.searchInputTextStyle,
    this.searchHintTextStyle,
    this.searchFieldBackgroundColor,
    this.searchFieldContentPadding,
    this.searchIconColor,
    this.searchFieldBorderRadius,
    this.emptyUsersMessage = 'No users available right now.',
    this.emptyConversationsMessage = 'No conversations available yet.',
    this.conversationSearchNoResultsMessage = '"{query}" not found.',
    this.emptyUsersBuilder,
    this.emptyConversationsBuilder,
    this.conversationSearchNoResultsBuilder,
    this.showStartChatFab = true,
    this.enableReactions = true,
    this.reactionOptions = const ['👍', '❤️', '😂', '😮', '😢', '🙏'],
    this.showDateSeparators = true,
    this.composerHintText = 'Type your message...',
    this.composerInputTextStyle,
    this.composerHintTextStyle,
    this.composerFieldBackgroundColor,
    this.composerFieldContentPadding,
    this.attachmentSheetTitle = 'Attachments',
    this.attachmentOptions,
    this.theme,
    this.desktopBreakpoint = 980,
    this.emptyMessagesMessage = 'No messages yet.',
    this.emptyMessagesBuilder,
    this.isConversationLoading = false,
    this.loadingConversationId,
    this.loadingMessagesBuilder,
    this.threadTransitionDuration = const Duration(milliseconds: 180),
    this.remoteTypingUsers = const [],
    this.typingIndicatorPrefix = '',
    this.onTypingStart,
    this.onTypingStop,
    this.showHeaderEditButton = true,
    this.showHeaderTitle = true,
    this.showHeaderComposeButton = true,
    this.startNewChatEmptyBuilder,
    this.startNewChatUsersLoading = false,
    this.suggestedUsers,
    this.suggestedDirectory,
    this.startNewChatUsers,
    this.startNewChatDirectory,
    this.startNewChatController,
    this.startNewChatPresenter,
    this.groupSelectionListMode =
        MessengerGroupSelectionListMode.separateSelectedSection,
    this.startNewChatUserItemBuilder,
    this.selectedUsersSectionBuilder,
    this.fabBackgroundColor,
    this.fabForegroundColor,
    this.fabIcon,
    this.fabHeroTag,
    this.userListPadding,
    this.userListItemSpacing = 6,
    this.userListItemStyle = const MessengerUserListItemStyle(),
    this.userListItemBuilder,
    this.enablePackageMediaSending = false,
    this.mediaChatClient,
    this.mediaChatAuth,
    this.mediaSenderId,
    this.mediaPicker,
    this.mediaRecorder,
    this.onPreparePickedMedia,
    this.onMediaSendStart,
    this.onMediaSendProgress,
    this.onMediaSendError,
    this.onMediaMessageSent,
    this.onMediaMessageSentForConversation,
    this.autoScrollThreadToBottom = true,
    this.threadScrollToBottomAnimated = false,
    this.threadScrollToBottomAnimationDuration =
        const Duration(milliseconds: 240),
    this.threadScrollToBottomAnimationCurve = Curves.easeOut,
    this.threadLoadingStyle,
    this.threadFetchLoadingMode =
        MessengerThreadFetchLoadingMode.replaceMessageList,
    this.threadFetchLoadingBuilder,
    this.prepareOutgoingConversation,
    this.onMobileThreadClosed,
    this.onThreadVisibilityChanged,
    this.mobileThreadApplyBottomSafeArea = true,
    this.hostBottomObstacle = 0,
    this.onHostModalSheetVisibilityChanged,
    this.emptyInboxBuilder,
    this.suggestedPeopleBuilder,
    this.onEditGroupConversation,
    this.onAddPeopleToGroupConversation,
    this.onDeleteConversation,
    this.composerReplyDraft,
    this.onComposerReplyDraftChanged,
    this.composerEditMessageId,
    this.composerFocusNode,
    this.attachmentCaptionTextStyle,
    this.attachmentOptionTextStyle,
    this.packageDialogTheme,
    this.threadViewOverrides,
    this.showAvailablePeopleOnMobileInbox = false,
    this.availablePeopleUsers,
    this.conversationSectionHeaderBuilder,
    this.availablePeopleSectionHeaderBuilder,
    this.availablePeopleItemBuilder,
    this.availablePeopleEmptyMessage =
        'No more people available to start a chat with.',
    this.showAssociatedPeopleOnThread = false,
    this.associatedPeopleUsers,
    this.associatedPeopleSectionHeaderBuilder,
    this.associatedPeopleItemBuilder,
    this.associatedPeopleEmptyMessage =
        'No more associated people available to start a chat with.',
    this.mediaCache,
    this.mediaCacheHeaders,
    this.mediaCacheHeadersForUrl,
    this.clearMediaCacheOnLogout = true,
    this.mediaBaseUrl,
    this.enableVoiceTranscription = false,
    this.fetchVoiceTranscription,
  });

  final String currentUserId;
  final String? currentPlatformUserId;
  final String currentUserName;
  final List<MessengerConversation> conversations;
  final List<MessengerUser> users;
  final String? selectedConversationId;
  final List<MessengerChatMessage> messages;
  final TextEditingController composerController;
  final ScrollController messagesScrollController;
  final bool isSending;
  final bool isRecording;

  /// Reloads conversations/users from the host. Used by the header Edit
  /// action and by pull-to-refresh on the conversation list when
  /// [enablePullToRefresh] is true.
  final Future<void> Function() onRefresh;

  /// When true (default), the conversation list pane wraps its scrollable
  /// body in a [RefreshIndicator] that calls [onRefresh].
  final bool enablePullToRefresh;

  /// When true, the list pane shows an in-pane loader: [MessengerConversationList]
  /// replaces its peer scroll body with a centered spinner, and the empty-inbox
  /// slot (when shown) does the same unless [suggestedPaneLoadingBuilder] is set.
  final bool isListPaneRefreshing;

  /// Overrides the default centered spinner while [isListPaneRefreshing] is true
  /// on [MessengerConversationList].
  final WidgetBuilder? conversationListLoadingBuilder;

  /// Overrides loading UI for the empty-inbox slot ([emptyInboxBuilder] or
  /// [suggestedPeopleBuilder]) when [isListPaneRefreshing] is true. Falls back
  /// to [conversationListLoadingBuilder], then [MessengerDefaultInlineLoading].
  final WidgetBuilder? suggestedPaneLoadingBuilder;

  final VoidCallback onLogout;
  final FutureOr<void> Function(String conversationId) onSelectConversation;
  final FutureOr<void> Function(MessengerUser user) onOpenDirectChat;
  final FutureOr<void> Function(List<MessengerUser> selectedUsers)?
      onCreateGroupSelected;
  final FutureOr<void> Function(MessengerGroupCreateRequest request)?
      onCreateGroupRequested;
  final bool isCreatingGroup;
  final MessengerGroupNameInputBehavior groupNameInputBehavior;
  final String groupNameFieldLabelText;
  final String groupNameFieldHintText;
  final String groupNameRequiredErrorText;

  /// Minimum peers to select when creating a group (default 1).
  final int groupMinSelectionCount;

  /// Fallback name when group name input is hidden/optional and empty.
  final String defaultGroupNameWhenEmpty;

  final VoidCallback onSend;
  final VoidCallback onPickImage;
  final VoidCallback onPickAudio;
  final VoidCallback onToggleRecording;
  final VoidCallback? onPickCamera;
  final VoidCallback? onPickDocument;
  final VoidCallback? onPickVideo;
  final Future<void> Function(String messageId, String reactionType)? onReact;
  final Future<void> Function(String messageId, String reactionType)?
      onRemoveReaction;
  final Future<void> Function(String messageId)? onDelete;
  final Future<void> Function(String messageId)? onMarkSeen;
  final bool Function(MessengerChatMessage message)? canDeleteMessage;
  final Future<void> Function(String messageId, String currentText)?
      onEditMessage;
  final bool Function(MessengerChatMessage message)? canEditMessage;
  final MessengerSearchVisibility searchVisibility;

  /// Host-owned search field for the conversation list pane.
  final TextEditingController? conversationSearchController;

  final int searchThreshold;
  final String searchHintText;
  final TextStyle? searchInputTextStyle;
  final TextStyle? searchHintTextStyle;
  final Color? searchFieldBackgroundColor;
  final EdgeInsetsGeometry? searchFieldContentPadding;
  final Color? searchIconColor;
  final double? searchFieldBorderRadius;
  final String emptyUsersMessage;
  final String emptyConversationsMessage;
  final String conversationSearchNoResultsMessage;
  final WidgetBuilder? emptyUsersBuilder;
  final WidgetBuilder? emptyConversationsBuilder;
  final Widget Function(BuildContext context, String query)?
      conversationSearchNoResultsBuilder;
  final bool showStartChatFab;
  final bool enableReactions;
  final List<String> reactionOptions;
  final bool showDateSeparators;
  final String composerHintText;
  final TextStyle? composerInputTextStyle;
  final TextStyle? composerHintTextStyle;
  final Color? composerFieldBackgroundColor;
  final EdgeInsetsGeometry? composerFieldContentPadding;
  final String attachmentSheetTitle;
  final List<MessengerAttachmentOption>? attachmentOptions;
  final TextStyle? attachmentOptionTextStyle;
  final MessengerThemeData? theme;
  final double desktopBreakpoint;
  final String emptyMessagesMessage;
  final WidgetBuilder? emptyMessagesBuilder;
  final bool isConversationLoading;
  final String? loadingConversationId;
  final WidgetBuilder? loadingMessagesBuilder;
  final Duration threadTransitionDuration;
  final List<MessengerTypingUser> remoteTypingUsers;
  final String typingIndicatorPrefix;
  final Future<void> Function(String conversationId)? onTypingStart;
  final Future<void> Function(String conversationId)? onTypingStop;
  final bool showHeaderEditButton;
  final bool showHeaderTitle;
  final bool showHeaderComposeButton;
  final WidgetBuilder? startNewChatEmptyBuilder;

  /// Passed to [MessengerConversationList.startNewChatUsersLoading].
  final bool startNewChatUsersLoading;

  /// Optional user rows for the suggested-people slot when the inbox is empty.
  /// When null, [users] is passed to [suggestedPeopleBuilder].
  final List<MessengerUser>? suggestedUsers;

  /// Debounced search and/or pagination for the suggested-people pane.
  ///
  /// When non-null, the shell wraps [suggestedPeopleBuilder] output in
  /// [MessengerSuggestedDirectoryScope].
  final MessengerSuggestedPeopleDirectory? suggestedDirectory;

  /// Optional directory rows for the Start New Chat sheet only.
  ///
  /// When null, the sheet uses [users] (see [MessengerConversationList]).
  final List<MessengerUser>? startNewChatUsers;

  /// Debounced server search and/or pagination for the Start New Chat sheet.
  final MessengerStartNewChatDirectory? startNewChatDirectory;

  /// Programmatic entry point for opening the start-new-chat picker.
  final MessengerStartNewChatController? startNewChatController;

  /// When set, all start-new-chat entry points use this presenter instead of
  /// the package default bottom sheet.
  final MessengerStartNewChatPresenter? startNewChatPresenter;

  /// How selected users appear in the group-creation user list.
  final MessengerGroupSelectionListMode groupSelectionListMode;

  /// Custom row builder for the Start New Chat picker.
  final MessengerStartNewChatUserItemBuilder? startNewChatUserItemBuilder;

  /// Custom selected-users section for group mode (chips card).
  final MessengerStartNewChatSelectedUsersSectionBuilder?
      selectedUsersSectionBuilder;

  final Color? fabBackgroundColor;
  final Color? fabForegroundColor;
  final IconData? fabIcon;
  final Object? fabHeroTag;
  final EdgeInsetsGeometry? userListPadding;
  final double userListItemSpacing;

  /// Visual tokens for the default conversation list row card. Ignored when
  /// [userListItemBuilder] is set unless the builder delegates to
  /// [MessengerConversationListItem].
  final MessengerUserListItemStyle userListItemStyle;

  /// Replaces each conversation list row with a custom widget. [data] includes
  /// display strings, group-avatar flags, and tap handling. Use
  /// [MessengerConversationListItem] inside the builder to reuse the package
  /// default card.
  final Widget Function(BuildContext context, MessengerUserListItemData data)?
      userListItemBuilder;
  final bool enablePackageMediaSending;
  final ChatClient? mediaChatClient;
  final ChatAuth? mediaChatAuth;
  final String? mediaSenderId;
  final MessengerMediaPicker? mediaPicker;
  final MessengerAudioRecorder? mediaRecorder;
  final MessengerPreparePickedMedia? onPreparePickedMedia;
  final ValueChanged<MessengerChatMessage>? onMediaSendStart;
  final void Function(String pendingMessageId, double progress)?
      onMediaSendProgress;
  final void Function(String pendingMessageId, Object error)? onMediaSendError;
  final ValueChanged<MessengerChatMessage>? onMediaMessageSent;
  final void Function(String conversationId, ChatMessage message)?
      onMediaMessageSentForConversation;

  /// When true, [MessengerChatShell] scrolls [messagesScrollController] to the
  /// latest message after conversation changes, loading state changes, or the
  /// message list grows / last message id changes.
  final bool autoScrollThreadToBottom;

  /// When false (default), uses [MessengerThreadScroll.scheduleJumpToBottom].
  final bool threadScrollToBottomAnimated;

  final Duration threadScrollToBottomAnimationDuration;
  final Curve threadScrollToBottomAnimationCurve;

  /// Customizes the default **empty-thread** loading placeholder when
  /// [loadingMessagesBuilder] is null. See [threadFetchLoadingMode] for reload
  /// behavior when messages are already shown.
  final MessengerThreadLoadingStyle? threadLoadingStyle;

  /// When the selected conversation is loading and messages are already shown.
  final MessengerThreadFetchLoadingMode threadFetchLoadingMode;

  /// Replaces the message list during refetch when [threadFetchLoadingMode] is
  /// [MessengerThreadFetchLoadingMode.replaceMessageList].
  final WidgetBuilder? threadFetchLoadingBuilder;

  /// When set, invoked before package media upload so the host can replace a
  /// placeholder conversation id (for example a draft direct chat) with a
  /// real server id. Return null to abort the send.
  final Future<String?> Function(String conversationId)?
      prepareOutgoingConversation;

  /// Called after the full-screen mobile thread route is popped (back), with
  /// the [conversationId] for the thread that was shown. Hosts should call
  /// [ChatSession.leaveConversation] (or equivalent) so the socket inbox no
  /// longer treats that room as active (otherwise inbound messages can still
  /// emit read receipts for the sender).
  final void Function(String conversationId)? onMobileThreadClosed;

  /// Called when the message thread UI is shown or hidden.
  ///
  /// Wire to [ChatSession.setThreadVisible] so read receipts and
  /// [markConversationRead] only run while the user can see the thread.
  final ValueChanged<bool>? onThreadVisibilityChanged;

  /// Whether the pushed mobile thread applies bottom [SafeArea].
  ///
  /// Set to false when the host already insets content above a floating bottom
  /// nav (otherwise the composer sits too high). Defaults to true for
  /// standalone hosts that rely on SafeArea for the home indicator.
  final bool mobileThreadApplyBottomSafeArea;

  /// Bottom inset for host chrome above the navigator (floating tab bar).
  ///
  /// Applied on the pushed mobile thread route where [MessengerHostChrome] on
  /// the inbox shell is not an ancestor of message bubbles.
  final double hostBottomObstacle;

  /// See [MessengerHostChrome.onHostModalSheetVisibilityChanged].
  final ValueChanged<bool>? onHostModalSheetVisibilityChanged;

  /// Optional full-pane replacement when [conversations] is empty.
  ///
  /// When non-null, takes precedence over [suggestedPeopleBuilder]. The shell
  /// renders this builder's widget in place of the conversation list pane
  /// (mobile and desktop) without [MessengerListSearchChrome] wrapping.
  ///
  /// When null, [suggestedPeopleBuilder] and the conversation list empty
  /// placeholders behave as before.
  final WidgetBuilder? emptyInboxBuilder;

  /// Optional opt-in slot for an introductory "Suggested people" surface
  /// (typically a [MessengerSuggestedPeoplePanel]). When non-null and
  /// [conversations] is empty (and [emptyInboxBuilder] is null), the shell
  /// renders this builder's widget in place of the conversation list pane
  /// (mobile and desktop). When null, the conversation list and its existing
  /// empty placeholder are unchanged.
  ///
  /// The [users] argument is [suggestedUsers] when set, otherwise [users].
  ///
  /// The returned widget is wrapped in [MessengerListSearchChrome] using the
  /// same [searchFieldBackgroundColor], [searchIconColor], [searchHintTextStyle],
  /// [searchFieldContentPadding], [searchFieldBorderRadius], and
  /// [searchInputTextStyle] as [MessengerConversationList], so
  /// [MessengerSuggestedPeoplePanel] search and group-name fields stay aligned
  /// with the inbox and start-new-chat sheet without extra wiring.
  ///
  /// The third argument is the shell-provided opener: on mobile it runs the
  /// same direct-chat flow as the conversation list (including navigation to
  /// the full-screen thread). On desktop it only invokes the host callback.
  final Widget Function(
    BuildContext context,
    List<MessengerUser> users,
    Future<void> Function(MessengerUser user) openDirectChat,
  )? suggestedPeopleBuilder;

  final FutureOr<void> Function(MessengerConversation conversation)?
      onEditGroupConversation;
  final FutureOr<void> Function(MessengerConversation conversation)?
      onAddPeopleToGroupConversation;

  /// Deletes the conversation (host API, cache, etc.).
  ///
  /// On mobile the thread is a pushed route. After this completes without
  /// throwing, the shell dismisses that route (via [NavigatorState.pop] or
  /// [NavigatorState.removeRoute] when a root delete dialog sits above it) so
  /// the user returns to the inbox without relying on host list/selection timing.
  ///
  /// The shell also closes that route when the opened conversation disappears
  /// from [conversations] and [selectedConversationId] no longer pins it (for
  /// example sync from another device). Do not pop that same route yourself in
  /// this callback, or navigation can pop twice.
  final FutureOr<void> Function(MessengerConversation conversation)?
      onDeleteConversation;

  /// Shown above the composer while replying to a message (swipe-to-reply).
  final MessengerComposerReplyDraft? composerReplyDraft;

  /// Host owns draft state; invoked when the user swipes to reply or cancels.
  final ValueChanged<MessengerComposerReplyDraft?>? onComposerReplyDraftChanged;

  /// When set, the thread composer is editing this message id (host-owned).
  final String? composerEditMessageId;

  /// Optional [FocusNode] for the thread composer field.
  final FocusNode? composerFocusNode;

  /// Passed through to each [MessengerMessageBubble] in the thread.
  final TextStyle? attachmentCaptionTextStyle;

  /// Merged with [Theme.of] for package-owned dialogs (delete confirmations,
  /// image preview). Pass a full [ThemeData] from
  /// `Theme.of(context).copyWith(dialogTheme: …)` so overrides stay complete.
  final ThemeData? packageDialogTheme;

  /// Optional host overrides for thread header, messages, and composer.
  final MessengerThreadViewOverrides? threadViewOverrides;

  /// When true on mobile, appends a deduplicated available-people section below
  /// conversation rows in the inbox list. Defaults to false (v1 unchanged).
  final bool showAvailablePeopleOnMobileInbox;

  /// People directory for the optional mobile available-people section.
  final List<MessengerUser>? availablePeopleUsers;

  /// Optional header above conversation rows when
  /// [showAvailablePeopleOnMobileInbox] is active.
  final Widget Function(BuildContext context, int conversationEntryCount)?
      conversationSectionHeaderBuilder;

  /// Optional header above the available-people inbox section.
  final Widget Function(BuildContext context, int availablePeopleCount)?
      availablePeopleSectionHeaderBuilder;

  /// Custom row builder for available people without a conversation.
  final Widget Function(BuildContext context, MessengerAvailablePersonData data)?
      availablePeopleItemBuilder;

  /// Empty copy for the available-people inbox section.
  final String availablePeopleEmptyMessage;

  /// When true, shows associated people below the conversation thread header.
  final bool showAssociatedPeopleOnThread;

  /// People directory for the optional associated-people thread panel.
  final List<MessengerUser>? associatedPeopleUsers;

  /// Optional header above associated people in the open thread.
  final Widget Function(BuildContext context, int associatedPeopleCount)?
      associatedPeopleSectionHeaderBuilder;

  /// Custom builder for associated people rows in the open thread.
  final Widget Function(BuildContext context, MessengerAvailablePersonData data)?
      associatedPeopleItemBuilder;

  /// Empty copy for the associated-people thread panel.
  final String associatedPeopleEmptyMessage;

  /// Optional disk cache for message images and voice. Defaults to
  /// [DefaultMessengerMediaCache] when null.
  final MessengerMediaCache? mediaCache;

  /// Static HTTP headers for cached media downloads (e.g. `Authorization`).
  final Map<String, String>? mediaCacheHeaders;

  /// Per-URL headers when static [mediaCacheHeaders] are insufficient.
  final Future<Map<String, String>> Function(String url)?
      mediaCacheHeadersForUrl;

  /// When true (default), [onLogout] clears the media cache first.
  final bool clearMediaCacheOnLogout;

  /// Origin for resolving relative attachment URLs (e.g. API base URL).
  /// When null, uses [mediaChatClient] config [ChatServiceConfig.apiBaseUrl].
  final String? mediaBaseUrl;

  /// When true, default voice bubbles may show a “View Transcription” row.
  ///
  /// Off by default. The row appears only when [fetchVoiceTranscription] is
  /// set and/or [MessengerChatMessage.transcribedMessage] is non-empty.
  /// Custom [threadViewOverrides] voice builders are not wrapped; hosts that
  /// replace voice content must reimplement transcription themselves.
  final bool enableVoiceTranscription;

  /// Optional host loader for on-demand transcription.
  ///
  /// Invoked as `(conversationId, messageId)` using the selected chat id.
  /// Ignored when [enableVoiceTranscription] is false.
  final MessengerVoiceTranscriptionFetcher? fetchVoiceTranscription;

  @override
  State<MessengerChatShell> createState() => _MessengerChatShellState();
}

class _MessengerChatShellState extends State<MessengerChatShell> {
  bool _microphoneSettingsDialogOpen = false;
  String _openingDirectUserId = '';
  String _openingConversationId = '';
  final PendingMediaStore _pendingMediaStore = PendingMediaStore();
  final LocalMessageOverlay _localMessageOverlay = LocalMessageOverlay();
  final MediaOrchestratorCache _mediaOrchestratorCache = MediaOrchestratorCache();
  final MessengerVoiceTranscriptionCache _voiceTranscriptionCache =
      MessengerVoiceTranscriptionCache();
  late final OutgoingMediaSender _outgoingMediaSender;
  late final RecordingController _recordingController;
  late ThreadImagePrefetcher _threadImagePrefetcher;
  final ValueNotifier<int> _mobileThreadVersion = ValueNotifier<int>(0);

  /// Ensures at most one auto-[Navigator.maybePop] is scheduled for the
  /// full-screen mobile thread while [ValueListenableBuilder] rebuilds.
  bool _mobileThreadAutoClosePopScheduled = false;

  /// True while the pushed mobile conversation route is on screen.
  ///
  /// Mobile [build] reports list-pane visibility as hidden; without this flag
  /// that would incorrectly clear thread-visible while the route is open.
  bool _mobileThreadRouteActive = false;

  Widget _wrapHostChrome(Widget child) {
    if (widget.hostBottomObstacle <= 0 &&
        widget.onHostModalSheetVisibilityChanged == null) {
      return child;
    }
    return MessengerHostChrome(
      bottomObstacle: widget.hostBottomObstacle,
      onHostModalSheetVisibilityChanged:
          widget.onHostModalSheetVisibilityChanged,
      child: child,
    );
  }
  bool? _lastReportedThreadVisible;
  late MessengerMediaCache _mediaCache;
  final GlobalKey<MessengerConversationListState> _conversationListKey =
      GlobalKey<MessengerConversationListState>();
  ValueNotifier<MessengerStartNewChatSheetLiveData>? _startNewChatSheetLive;
  late final MessengerStartNewChatOpener _startNewChatOpener;

  void _reportThreadVisibility(bool visible) {
    if (_lastReportedThreadVisible == visible) {
      return;
    }
    _lastReportedThreadVisible = visible;
    widget.onThreadVisibilityChanged?.call(visible);
  }

  bool _hasSelectedConversation() {
    final id = widget.selectedConversationId?.trim();
    return id != null && id.isNotEmpty;
  }

  bool _isDesktopLayout(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= widget.desktopBreakpoint;
  }

  void _syncDesktopThreadVisibility() {
    if (!mounted || !_isDesktopLayout(context)) {
      return;
    }
    _reportThreadVisibility(_hasSelectedConversation());
  }

  void _syncMobileThreadVisibility() {
    if (!mounted || _isDesktopLayout(context)) {
      return;
    }
    // List pane only reports hidden; the pushed thread route reports visible.
    _reportThreadVisibility(_mobileThreadRouteActive);
  }

  String? get _mediaBaseOrigin => ThreadImagePrefetcher.computeMediaBaseOrigin(
        mediaBaseUrl: widget.mediaBaseUrl,
        mediaChatClient: widget.mediaChatClient,
      );

  Map<String, String> get _resolvedStaticMediaHeaders =>
      ThreadImagePrefetcher.resolvedStaticMediaHeaders(
        mediaCacheHeaders: widget.mediaCacheHeaders,
        mediaChatAuth: widget.mediaChatAuth,
      );

  void _onOutgoingMediaChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
    _scheduleMobileThreadRefresh();
  }

  /// Extensions in `shell/*.part.dart` must use this instead of [setState]
  /// (protected on [State]).
  void _updateState(VoidCallback fn) {
    setState(fn);
  }

  OutgoingMediaSenderHost _outgoingMediaHost() {
    return OutgoingMediaSenderHost(
      enablePackageMediaSending: widget.enablePackageMediaSending,
      mediaChatClient: widget.mediaChatClient,
      mediaChatAuth: widget.mediaChatAuth,
      mediaSenderId: widget.mediaSenderId,
      mediaPicker: widget.mediaPicker,
      mediaRecorder: widget.mediaRecorder,
      currentUserId: widget.currentUserId,
      currentUserName: widget.currentUserName,
      selectedConversationId: widget.selectedConversationId,
      composerController: widget.composerController,
      composerReplyDraft: widget.composerReplyDraft,
      prepareOutgoingConversation: widget.prepareOutgoingConversation,
      onSend: widget.onSend,
      onPreparePickedMedia: widget.onPreparePickedMedia,
      onMediaSendStart: widget.onMediaSendStart,
      onMediaSendProgress: widget.onMediaSendProgress,
      onMediaSendError: widget.onMediaSendError,
      onMediaMessageSent: widget.onMediaMessageSent,
      onMediaMessageSentForConversation:
          widget.onMediaMessageSentForConversation,
      onComposerReplyDraftChanged: widget.onComposerReplyDraftChanged,
      mediaBaseOrigin: _mediaBaseOrigin,
    );
  }

  void _handleLogout() {
    if (widget.clearMediaCacheOnLogout) {
      unawaited(_mediaCache.clear());
    }
    widget.onLogout();
  }

  void _scheduleMediaPrefetch() {
    _threadImagePrefetcher.schedulePrefetch();
  }

  @override
  void initState() {
    super.initState();
    _outgoingMediaSender = OutgoingMediaSender(
      pendingStore: _pendingMediaStore,
      localOverlay: _localMessageOverlay,
      orchestratorCache: _mediaOrchestratorCache,
      onChanged: _onOutgoingMediaChanged,
      isMounted: () => mounted,
    );
    _recordingController = RecordingController(
      pendingStore: _pendingMediaStore,
      resolveOrchestrator: _buildOrchestrator,
      onChanged: _onOutgoingMediaChanged,
      isMounted: () => mounted,
      onToggleRecording: widget.onToggleRecording,
      onMediaSendError: (phase, error) =>
          widget.onMediaSendError?.call(phase, error),
      showSettingsPrompt: _showMicrophoneSettingsPrompt,
    );
    _startNewChatOpener = _openStartNewChat;
    widget.startNewChatController?.attachHandler(_startNewChatOpener);
    _mediaCache = widget.mediaCache ?? DefaultMessengerMediaCache();
    _threadImagePrefetcher = ThreadImagePrefetcher(
      mediaCache: _mediaCache,
      messages: () => widget.messages,
      isMounted: () => mounted,
      mediaBaseOrigin: () => _mediaBaseOrigin,
      staticMediaHeaders: () => _resolvedStaticMediaHeaders,
      headersForUrl: widget.mediaCacheHeadersForUrl,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      // Never treat a list-only mobile selection as "thread visible" — that was
      // marking conversations read without the user opening them.
      if (_isDesktopLayout(context)) {
        _syncDesktopThreadVisibility();
      } else {
        _syncMobileThreadVisibility();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !widget.autoScrollThreadToBottom ||
          widget.messages.isEmpty) {
        return;
      }
      _runThreadScrollToBottom();
    });
    if (widget.messages.isNotEmpty) {
      _scheduleMediaPrefetch();
    }
  }

  void _runThreadScrollToBottom() {
    if (widget.threadScrollToBottomAnimated) {
      MessengerThreadScroll.scheduleAnimateToBottom(
        widget.messagesScrollController,
        duration: widget.threadScrollToBottomAnimationDuration,
        curve: widget.threadScrollToBottomAnimationCurve,
      );
    } else {
      MessengerThreadScroll.scheduleJumpToBottom(
        widget.messagesScrollController,
      );
    }
  }

  void _scheduleMobileThreadRefresh() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _mobileThreadVersion.value++;
    });
  }

  /// Completes after the next frame, so parent/host [setState]/notifier updates
  /// can rebuild this widget before we read [MessengerChatShell.selectedConversationId].
  Future<void> _waitUntilPostFrame() async {
    final completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    await completer.future;
  }

  String? _conversationKey(String? conversationId) =>
      PendingMediaStore.conversationKey(conversationId);

  List<MessengerPickedMedia> _pendingForKey(String? conversationId) =>
      _pendingMediaStore.pendingForKey(conversationId);

  void _removePendingMediaAt(String conversationId, int index) {
    setState(() {
      _pendingMediaStore.removeAt(conversationId, index);
    });
  }

  void _replacePendingMediaAt(
    String conversationId,
    int index,
    MessengerPickedMedia media,
  ) {
    setState(() {
      _pendingMediaStore.replaceAt(conversationId, index, media);
    });
  }

  void _clearPendingMedia(String conversationId) {
    setState(() {
      _pendingMediaStore.clear(conversationId);
    });
  }

  @override
  void didUpdateWidget(covariant MessengerChatShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldRefreshMobileThread =
        oldWidget.selectedConversationId != widget.selectedConversationId ||
            !identical(oldWidget.messages, widget.messages) ||
            !identical(oldWidget.conversations, widget.conversations) ||
            oldWidget.isConversationLoading != widget.isConversationLoading ||
            oldWidget.loadingConversationId != widget.loadingConversationId ||
            oldWidget.composerReplyDraft?.targetMessageId !=
                widget.composerReplyDraft?.targetMessageId ||
            oldWidget.composerEditMessageId != widget.composerEditMessageId ||
            _messengerRemoteTypingKey(oldWidget.remoteTypingUsers) !=
                _messengerRemoteTypingKey(widget.remoteTypingUsers) ||
            _messengerDeliveryStatusKey(oldWidget.messages) !=
                _messengerDeliveryStatusKey(widget.messages);
    if (shouldRefreshMobileThread) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        _mobileThreadVersion.value++;
      });
    }

    if (widget.autoScrollThreadToBottom &&
        _shouldScheduleThreadScrollToBottom(oldWidget)) {
      _runThreadScrollToBottom();
    }

    if (oldWidget.selectedConversationId != widget.selectedConversationId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        if (_isDesktopLayout(context)) {
          _syncDesktopThreadVisibility();
        } else {
          _syncMobileThreadVisibility();
        }
      });
    }

    if (!identical(oldWidget.messages, widget.messages)) {
      _scheduleMediaPrefetch();
    }

    if (oldWidget.startNewChatController != widget.startNewChatController) {
      oldWidget.startNewChatController?.detachHandler(_startNewChatOpener);
      widget.startNewChatController?.attachHandler(_startNewChatOpener);
    }

    final live = _startNewChatSheetLive;
    if (live != null) {
      final next = _buildStartNewChatSheetLiveData();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _startNewChatSheetLive != live) {
          return;
        }
        live.value = next;
      });
    }
  }

  @override
  void dispose() {
    widget.startNewChatController?.detachHandler(_startNewChatOpener);
    _startNewChatSheetLive = null;
    _reportThreadVisibility(false);
    _threadImagePrefetcher.dispose();
    _mobileThreadVersion.dispose();
    super.dispose();
  }

  bool _shouldScheduleThreadScrollToBottom(MessengerChatShell oldWidget) {
    if (oldWidget.selectedConversationId != widget.selectedConversationId) {
      return true;
    }
    if (oldWidget.isConversationLoading != widget.isConversationLoading) {
      return true;
    }
    final oldMessages = oldWidget.messages;
    final newMessages = widget.messages;
    if (oldMessages.length != newMessages.length) {
      return true;
    }
    if (oldMessages.isEmpty) {
      return false;
    }
    return oldMessages.last.id != newMessages.last.id;
  }

  List<MessengerChatMessage> _messagesForConversation(String? conversationId) {
    return _localMessageOverlay.messagesForConversation(
      conversationId,
      widget.messages,
    );
  }

  MessengerMediaSendOrchestrator? _buildOrchestrator() {
    return _mediaOrchestratorCache.resolve(
      enablePackageMediaSending: widget.enablePackageMediaSending,
      client: widget.mediaChatClient,
      auth: widget.mediaChatAuth,
      senderId: widget.mediaSenderId,
      picker: widget.mediaPicker,
      recorder: widget.mediaRecorder,
    );
  }

  Future<void> _showMicrophoneSettingsPrompt(String message) async {
    if (!mounted || _microphoneSettingsDialogOpen) {
      return;
    }
    _microphoneSettingsDialogOpen = true;
    try {
      final shouldOpenSettings = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => wrapMessengerPackageDialogTheme(
          ambientContext: context,
          packageDialogTheme: widget.packageDialogTheme,
          child: AlertDialog(
            title: const Text('Microphone access required'),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Not now'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Open Settings'),
              ),
            ],
          ),
        ),
      );
      if (shouldOpenSettings == true && mounted) {
        await AppSettings.openAppSettings();
      }
    } finally {
      _microphoneSettingsDialogOpen = false;
    }
  }
  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.sizeOf(context).width >= widget.desktopBreakpoint;

    final shell = isDesktop
        ? Row(
            children: [
              SizedBox(
                width: 360,
                child: _buildDesktopConversationPane(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildThread(isMobile: false),
              ),
            ],
          )
        : _buildMobileConversationPane();

    // Visibility must not be reported during build (side effects). Sync after
    // the frame so list-only mobile never stays marked visible from a prior
    // desktop-style selection sync.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (isDesktop) {
        _syncDesktopThreadVisibility();
      } else {
        _syncMobileThreadVisibility();
      }
    });

    final scoped = MessengerVoiceTranscriptionScope(
      enabled: widget.enableVoiceTranscription,
      conversationId: widget.selectedConversationId,
      fetcher: widget.fetchVoiceTranscription,
      cache: _voiceTranscriptionCache,
      child: MessengerMediaCacheScope(
        cache: _mediaCache,
        staticHeaders: _resolvedStaticMediaHeaders,
        headersForUrl: widget.mediaCacheHeadersForUrl,
        mediaBaseOrigin: _mediaBaseOrigin,
        child: shell,
      ),
    );

    if (widget.theme == null) {
      return scoped;
    }

    return MessengerTheme(data: widget.theme!, child: scoped);
  }
}

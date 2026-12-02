import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';

import '../client/chat_auth.dart';
import '../client/chat_client.dart';
import '../client/inbox/delivery_status.dart';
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
import '../models/messenger_message_attachment.dart';
import '../utils/messenger_composer_attachments.dart';
import '../utils/messenger_media_url.dart';
import '../models/messenger_typing.dart';
import '../media/default_messenger_media_cache.dart';
import '../media/messenger_media_cache.dart';
import '../media/messenger_media_cache_scope.dart';
import '../theme/messenger_theme.dart';
import '../utils/messenger_thread_scroll.dart';
import 'messenger_chat_thread.dart';
import 'messenger_conversation_list.dart';
import 'messenger_list_search_chrome.dart';
import 'messenger_suggested_directory_scope.dart';
import 'messenger_default_inline_loading.dart';
import 'messenger_media_send_orchestrator.dart';
import 'messenger_start_new_chat_controller.dart';
import 'messenger_host_chrome.dart';
import 'messenger_start_new_chat_picker.dart';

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

  @override
  State<MessengerChatShell> createState() => _MessengerChatShellState();
}

class _MessengerChatShellState extends State<MessengerChatShell> {
  static const String _microphonePermissionMessage =
      'Microphone access is required to record an audio.';
  bool _microphoneSettingsDialogOpen = false;
  bool _microphoneDeniedOnce = false;
  String _openingDirectUserId = '';
  String _openingConversationId = '';
  final Map<String, List<MessengerChatMessage>> _localMessagesByConversation =
      <String, List<MessengerChatMessage>>{};
  final Map<String, List<MessengerPickedMedia>> _pendingMediaByConversation =
      <String, List<MessengerPickedMedia>>{};
  final Set<String> _mediaSendingConversationIds = <String>{};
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
  bool _packageRecording = false;
  String? _recordingConversationId;
  MessengerMediaSendOrchestrator? _cachedMediaOrchestrator;
  ChatClient? _cachedMediaClient;
  ChatAuth? _cachedMediaAuth;
  String? _cachedMediaSenderId;
  MessengerMediaPicker? _cachedMediaPicker;
  MessengerAudioRecorder? _cachedMediaRecorder;
  bool? _lastReportedThreadVisible;
  late MessengerMediaCache _mediaCache;
  Timer? _mediaPrefetchDebounce;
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

  String? get _mediaBaseOrigin {
    final explicit = widget.mediaBaseUrl?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return messengerMediaServerOrigin(explicit);
    }
    final apiBase = widget.mediaChatClient?.config.apiBaseUrl.trim() ?? '';
    if (apiBase.isEmpty) {
      return null;
    }
    return messengerMediaServerOrigin(apiBase);
  }

  String _resolveMediaUrl(String url) {
    return messengerAbsoluteMediaUrl(url, baseOrigin: _mediaBaseOrigin);
  }

  Map<String, String> get _resolvedStaticMediaHeaders {
    if (widget.mediaCacheHeaders != null &&
        widget.mediaCacheHeaders!.isNotEmpty) {
      return widget.mediaCacheHeaders!;
    }
    return widget.mediaChatAuth?.toApiHeaders() ?? const {};
  }

  Map<String, String> _mediaHeadersForUrl(String url) {
    return messengerHeadersForMediaUrl(
      url,
      headers: _resolvedStaticMediaHeaders,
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
    _mediaPrefetchDebounce?.cancel();
    _mediaPrefetchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) {
        return;
      }
      unawaited(_prefetchThreadImages());
    });
  }

  Future<void> _prefetchThreadImages() async {
    final urls = <String>{};
    for (final message in widget.messages) {
      for (final att in message.attachments) {
        if (att.kind == MessengerMessageAttachmentKind.image &&
            att.url.trim().isNotEmpty) {
          urls.add(_resolveMediaUrl(att.url));
        }
      }
      if (message.type == MessengerMessageType.image &&
          message.content.trim().isNotEmpty) {
        urls.add(_resolveMediaUrl(message.content));
      }
    }
    if (urls.isEmpty) {
      return;
    }
    final limited = urls.take(24);
    if (widget.mediaCacheHeadersForUrl != null) {
      for (final url in limited) {
        final headers = await widget.mediaCacheHeadersForUrl!(url);
        await _mediaCache.getFile(
          url,
          headers: messengerHeadersForMediaUrl(
            url,
            headers: headers,
            mediaBaseOrigin: _mediaBaseOrigin,
          ),
        );
      }
      return;
    }
    for (final url in limited) {
      await _mediaCache.getFile(url, headers: _mediaHeadersForUrl(url));
    }
  }

  @override
  void initState() {
    super.initState();
    _startNewChatOpener = _openStartNewChat;
    widget.startNewChatController?.attachHandler(_startNewChatOpener);
    _mediaCache = widget.mediaCache ?? DefaultMessengerMediaCache();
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

  /// Normalized map key for [_pendingMediaByConversation] (trimmed non-empty ids).
  String? _conversationKey(String? conversationId) {
    final trimmed = conversationId?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  List<MessengerPickedMedia> _pendingForKey(String? conversationId) {
    final key = _conversationKey(conversationId);
    if (key == null) {
      return const [];
    }
    return List<MessengerPickedMedia>.from(
      _pendingMediaByConversation[key] ?? const [],
    );
  }

  void _appendPendingMedia(
      String conversationId, List<MessengerPickedMedia> items) {
    if (items.isEmpty) {
      return;
    }
    setState(() {
      final current = List<MessengerPickedMedia>.from(
        _pendingMediaByConversation[conversationId] ?? const [],
      );
      current.addAll(items);
      _pendingMediaByConversation[conversationId] = current;
    });
  }

  void _removePendingMediaAt(String conversationId, int index) {
    setState(() {
      final current = List<MessengerPickedMedia>.from(
        _pendingMediaByConversation[conversationId] ?? const [],
      );
      if (index < 0 || index >= current.length) {
        return;
      }
      current.removeAt(index);
      if (current.isEmpty) {
        _pendingMediaByConversation.remove(conversationId);
      } else {
        _pendingMediaByConversation[conversationId] = current;
      }
    });
  }

  void _replacePendingMediaAt(
    String conversationId,
    int index,
    MessengerPickedMedia media,
  ) {
    setState(() {
      final current = List<MessengerPickedMedia>.from(
        _pendingMediaByConversation[conversationId] ?? const [],
      );
      if (index < 0 || index >= current.length) {
        return;
      }
      current[index] = media;
      _pendingMediaByConversation[conversationId] = current;
    });
  }

  void _clearPendingMedia(String conversationId) {
    setState(() {
      _pendingMediaByConversation.remove(conversationId);
    });
  }

  void _setPendingMedia(
      String conversationId, List<MessengerPickedMedia> items) {
    setState(() {
      if (items.isEmpty) {
        _pendingMediaByConversation.remove(conversationId);
      } else {
        _pendingMediaByConversation[conversationId] =
            List<MessengerPickedMedia>.from(items);
      }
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
    _mediaPrefetchDebounce?.cancel();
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

  /// Pops the pushed mobile thread [Route] without relying on
  /// [NavigatorState.pop]'s "top route" behavior.
  ///
  /// While the package delete confirmation is open it uses
  /// [showDialog](..., useRootNavigator: true). On hosts where that dialog and
  /// this thread share the same [Navigator], [Navigator.pop] with the thread
  /// [BuildContext] still removes the **overlay top** (the dialog). The dialog
  /// then [pop]s again and can remove the host page (double pop). When the
  /// thread route is not [ModalRoute.isCurrent], remove it explicitly instead.
  void _dismissPushedMobileThreadRoute(BuildContext routeContext) {
    if (!routeContext.mounted) {
      return;
    }
    final route = ModalRoute.of(routeContext);
    final navigator = Navigator.of(routeContext);
    if (route == null) {
      return;
    }
    if (route.isCurrent) {
      navigator.pop();
      return;
    }
    if (route.isActive) {
      navigator.removeRoute(route);
    }
  }

  /// When non-null (mobile pushed thread only), delete runs [host] then the
  /// shell pops that route once so hosts do not need to time [Navigator.pop]
  /// with [conversations] updates.
  FutureOr<void> Function(MessengerConversation conversation)?
      _wrapDeleteConversationWithMobilePop(
    BuildContext routeContext,
    FutureOr<void> Function(MessengerConversation conversation)? host,
  ) {
    if (host == null) {
      return null;
    }
    return (MessengerConversation c) async {
      // Suppress [ValueListenableBuilder]'s auto-[maybePop] when the opened
      // conversation disappears from [widget.conversations] (same frame as a
      // successful delete). Otherwise both this handler and the auto-close
      // schedule a pop: the second [maybePop] can remove the host GoRouter page
      // (e.g. dashboard) instead of only the pushed thread route.
      _mobileThreadAutoClosePopScheduled = true;
      try {
        await Future<void>.sync(() => host(c));
        if (!routeContext.mounted) {
          _mobileThreadAutoClosePopScheduled = false;
          return;
        }
        // Dismiss the pushed thread route. See [_dismissPushedMobileThreadRoute]
        // — plain [Navigator.pop] can remove a root delete dialog instead when
        // both live on the same navigator (GoRouter shells).
        _dismissPushedMobileThreadRoute(routeContext);
      } catch (_) {
        _mobileThreadAutoClosePopScheduled = false;
        rethrow;
      }
    };
  }

  Widget _buildThread({
    required bool isMobile,
    VoidCallback? onBack,
    String? fallbackConversationId,
    bool forceLoading = false,
    BuildContext? mobileRouteContextForDeletePop,
  }) {
    final hostTrimmed = widget.selectedConversationId?.trim();
    final fallbackTrimmed = fallbackConversationId?.trim();
    final hostHasSelection = hostTrimmed != null && hostTrimmed.isNotEmpty;
    final selectedConversationId = hostHasSelection
        ? hostTrimmed
        : (fallbackTrimmed != null && fallbackTrimmed.isNotEmpty
            ? fallbackTrimmed
            : null);
    final selectedConversation = _conversationForShellId(
          selectedConversationId,
        ) ??
        (selectedConversationId != null &&
                selectedConversationId.trim().isNotEmpty
            ? MessengerConversation(
                id: selectedConversationId.trim(),
                title: 'Chat',
                subtitle: '',
                avatarLabel: 'CH',
                createdAt: DateTime.now(),
              )
            : null);
    final isSelectedConversationLoading = selectedConversationId != null &&
        (forceLoading ||
            (widget.isConversationLoading &&
                (widget.loadingConversationId == null ||
                    _conversationIdsEqual(
                      widget.loadingConversationId,
                      selectedConversationId,
                    ))));
    final rawThreadMessages = _conversationIdsEqual(
      widget.selectedConversationId,
      selectedConversationId,
    )
        ? _messagesForConversation(widget.selectedConversationId)
        : const <MessengerChatMessage>[];
    final threadMessages = rawThreadMessages;
    final pendingMediaKey = _conversationKey(selectedConversationId);
    final pendingAttachments = _pendingForKey(selectedConversationId);
    final isMediaSending = pendingMediaKey != null &&
        _mediaSendingConversationIds.contains(pendingMediaKey);
    final isPackageRecording = _packageRecording &&
        selectedConversationId != null &&
        selectedConversationId == _recordingConversationId;

    return MessengerChatThread(
      isMobile: isMobile,
      onBack: onBack,
      threadViewOverrides: widget.threadViewOverrides,
      conversation: selectedConversation,
      messages: threadMessages,
      snapToBottomOnKeyboardInsetChange: widget.autoScrollThreadToBottom,
      isConversationLoading: isSelectedConversationLoading,
      loadingMessagesBuilder: widget.loadingMessagesBuilder,
      threadLoadingStyle: widget.threadLoadingStyle,
      threadFetchLoadingMode: widget.threadFetchLoadingMode,
      threadFetchLoadingBuilder: widget.threadFetchLoadingBuilder,
      contentTransitionDuration: widget.threadTransitionDuration,
      currentUserId: widget.currentUserId,
      composerController: widget.composerController,
      messagesScrollController: widget.messagesScrollController,
      isSending: widget.isSending || isMediaSending,
      isRecording: widget.isRecording || isPackageRecording,
      onSend: () {
        unawaited(_handleSendPressed(selectedConversationId));
      },
      onPickImage: () {
        unawaited(
          _handleMediaPick(
            kind: MessengerMediaKind.image,
            fallback: widget.onPickImage,
          ),
        );
      },
      onPickAudio: () {
        unawaited(
          _handleMediaPick(
            kind: MessengerMediaKind.voice,
            fallback: widget.onPickAudio,
          ),
        );
      },
      onStartRecording: () {
        unawaited(_handleStartRecording(selectedConversationId));
      },
      onFinishRecording: () {
        unawaited(_handleFinishRecording(selectedConversationId));
      },
      onCancelRecording: () {
        unawaited(_handleCancelRecording(selectedConversationId));
      },
      onToggleRecording: widget.onToggleRecording,
      onPickCamera: widget.onPickCamera == null
          ? null
          : () {
              unawaited(
                _handleMediaPick(
                  kind: MessengerMediaKind.camera,
                  fallback: widget.onPickCamera!,
                ),
              );
            },
      onPickVideo: widget.onPickVideo == null
          ? null
          : () {
              unawaited(
                _handleMediaPick(
                  kind: MessengerMediaKind.video,
                  fallback: widget.onPickVideo!,
                ),
              );
            },
      onPickDocument: widget.onPickDocument == null
          ? null
          : () {
              unawaited(
                _handleMediaPick(
                  kind: MessengerMediaKind.file,
                  fallback: widget.onPickDocument!,
                ),
              );
            },
      composerHintText: widget.composerHintText,
      composerInputTextStyle: widget.composerInputTextStyle,
      composerHintTextStyle: widget.composerHintTextStyle,
      composerFieldBackgroundColor: widget.composerFieldBackgroundColor,
      composerFieldContentPadding: widget.composerFieldContentPadding,
      attachmentSheetTitle: widget.attachmentSheetTitle,
      attachmentOptions: widget.attachmentOptions,
      attachmentOptionTextStyle: widget.attachmentOptionTextStyle,
      onReact: widget.onReact,
      onRemoveReaction: widget.onRemoveReaction,
      onDelete: widget.onDelete,
      onRetryUpload: (messageId) async {
        await _retryFailedUpload(selectedConversationId, messageId);
      },
      onMarkSeen: widget.onMarkSeen,
      canDeleteMessage: widget.canDeleteMessage,
      onEditMessage: widget.onEditMessage,
      canEditMessage: widget.canEditMessage,
      enableReactions: widget.enableReactions,
      reactionOptions: widget.reactionOptions,
      showDateSeparators: widget.showDateSeparators,
      emptyMessagesMessage: widget.emptyMessagesMessage,
      emptyMessagesBuilder: widget.emptyMessagesBuilder,
      remoteTypingUsers: widget.remoteTypingUsers,
      typingIndicatorPrefix: widget.typingIndicatorPrefix,
      onTypingStart: widget.onTypingStart,
      onTypingStop: widget.onTypingStop,
      pendingAttachments: pendingAttachments,
      onRemovePendingAttachment: pendingMediaKey == null
          ? null
          : (index) {
              _removePendingMediaAt(pendingMediaKey, index);
              _scheduleMobileThreadRefresh();
            },
      onReplacePendingAttachment: pendingMediaKey == null
          ? null
          : (index, media) {
              _replacePendingMediaAt(pendingMediaKey, index, media);
              _scheduleMobileThreadRefresh();
            },
      onClearAllPendingAttachments: pendingAttachments.isEmpty
          ? null
          : () {
              if (pendingMediaKey != null) {
                _clearPendingMedia(pendingMediaKey);
              }
              _scheduleMobileThreadRefresh();
            },
      composerReplyDraft: widget.composerReplyDraft,
      onComposerReplyDraftChanged: widget.onComposerReplyDraftChanged,
      composerFocusNode: widget.composerFocusNode,
      attachmentCaptionTextStyle: widget.attachmentCaptionTextStyle,
      packageDialogTheme: widget.packageDialogTheme,
      onEditGroupConversation: widget.onEditGroupConversation,
      onAddPeopleToGroupConversation: widget.onAddPeopleToGroupConversation,
      onDeleteConversation: mobileRouteContextForDeletePop == null
          ? widget.onDeleteConversation
          : _wrapDeleteConversationWithMobilePop(
              mobileRouteContextForDeletePop,
              widget.onDeleteConversation,
            ),
      showAssociatedPeopleOnThread: widget.showAssociatedPeopleOnThread,
      associatedPeopleUsers: widget.associatedPeopleUsers ??
          widget.availablePeopleUsers ??
          widget.users,
      associatedPeopleSectionHeaderBuilder:
          widget.associatedPeopleSectionHeaderBuilder,
      associatedPeopleItemBuilder: widget.associatedPeopleItemBuilder,
      associatedPeopleEmptyMessage: widget.associatedPeopleEmptyMessage,
      openingDirectUserId: _openingDirectUserId,
      currentPlatformUserId: widget.currentPlatformUserId,
      onOpenAssociatedPerson: isMobile
          ? _mobileOpenDirectChatAndShowThread
          : _desktopOpenDirectChat,
    );
  }

  Future<void> _openThreadRouteInternal(
    BuildContext context, {
    required MessengerThemeData themeData,
    required String? fallbackConversationId,
    required bool forceLoading,
  }) async {
    final selected = widget.selectedConversationId?.trim();
    final fallback = fallbackConversationId?.trim();
    final mobileClosedConversationId = (selected != null && selected.isNotEmpty)
        ? selected
        : (fallback != null && fallback.isNotEmpty ? fallback : '');

    _mobileThreadAutoClosePopScheduled = false;
    _mobileThreadRouteActive = true;
    _reportThreadVisibility(true);
    // Always wrap with this State's cache fields. [MessengerMediaCacheScope] is
    // a *child* of this State in [build], so [maybeOf(context)] here is null and
    // a pushed route would otherwise lose auth headers + media base origin —
    // which shows as "Unable to load image" until a refetch absolutizes URLs.
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) {
          // Host shells (e.g. VCare) already inset above the floating bottom nav.
          // Keep top SafeArea only so the composer sits just above the nav.
          Widget thread = Scaffold(
            body: SafeArea(
              bottom: widget.mobileThreadApplyBottomSafeArea,
              child: ValueListenableBuilder<int>(
                valueListenable: _mobileThreadVersion,
                builder: (_, __, ___) {
                  final hostSel = widget.selectedConversationId?.trim();
                  final hostHasSelection =
                      hostSel != null && hostSel.isNotEmpty;
                  final openedId = mobileClosedConversationId.trim();
                  if (openedId.isNotEmpty) {
                    final stillThere = widget.conversations.any(
                      (c) => c.id.trim() == openedId,
                    );
                    final hostPinsOpened = hostHasSelection &&
                        hostSel != null &&
                        hostSel == openedId;
                    if (!stillThere &&
                        !hostPinsOpened &&
                        !_mobileThreadAutoClosePopScheduled) {
                      // [_mobileThreadVersion] can change several times while the
                      // host updates [conversations] / selection; only one pop.
                      _mobileThreadAutoClosePopScheduled = true;
                      WidgetsBinding.instance.addPostFrameCallback((_) async {
                        if (!routeContext.mounted) {
                          return;
                        }
                        _dismissPushedMobileThreadRoute(routeContext);
                      });
                    }
                  }
                  return _buildThread(
                    isMobile: true,
                    mobileRouteContextForDeletePop: routeContext,
                    onBack: () {
                      _dismissPushedMobileThreadRoute(routeContext);
                    },
                    fallbackConversationId: fallbackConversationId?.trim(),
                    forceLoading: forceLoading &&
                        !hostHasSelection &&
                        !_conversationIdsEqual(
                          widget.selectedConversationId,
                          fallbackConversationId,
                        ),
                  );
                },
              ),
            ),
          );
          thread = MessengerMediaCacheScope(
            cache: _mediaCache,
            staticHeaders: _resolvedStaticMediaHeaders,
            headersForUrl: widget.mediaCacheHeadersForUrl,
            mediaBaseOrigin: _mediaBaseOrigin,
            child: thread,
          );
          return MessengerTheme(
            data: themeData,
            child: _wrapHostChrome(thread),
          );
        },
      ),
    );
    _mobileThreadAutoClosePopScheduled = false;
    _mobileThreadRouteActive = false;
    _reportThreadVisibility(false);
    if (!mounted) {
      return;
    }
    if (mobileClosedConversationId.isNotEmpty) {
      widget.onMobileThreadClosed?.call(mobileClosedConversationId);
    }
  }

  List<MessengerChatMessage> _messagesForConversation(String? conversationId) {
    if (conversationId == null) {
      return widget.messages;
    }
    final key = conversationId.trim();
    final local = _localMessagesByConversation[key] ?? const [];
    if (local.isEmpty) {
      return widget.messages;
    }
    final localById = <String, MessengerChatMessage>{
      for (final item in local) item.id: item,
    };
    final merged = <MessengerChatMessage>[];
    final seen = <String>{};
    for (final hostMsg in widget.messages) {
      final localMsg = localById[hostMsg.id];
      // Prefer local when the host echo is missing attachment URLs (common right
      // after media send before REST refetch).
      if (localMsg != null &&
          localMsg.attachments.isNotEmpty &&
          hostMsg.attachments.isEmpty) {
        merged.add(localMsg);
      } else {
        merged.add(hostMsg);
      }
      seen.add(hostMsg.id);
    }
    for (final localMsg in local) {
      if (!seen.contains(localMsg.id)) {
        merged.add(localMsg);
      }
    }
    merged.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return merged;
  }

  MessengerMediaSendOrchestrator? _buildOrchestrator() {
    if (!widget.enablePackageMediaSending) {
      _clearOrchestratorCache();
      return null;
    }
    final client = widget.mediaChatClient;
    final auth = widget.mediaChatAuth;
    final senderId = widget.mediaSenderId;
    final picker = widget.mediaPicker;
    final recorder = widget.mediaRecorder;
    if (client == null ||
        auth == null ||
        senderId == null ||
        senderId.isEmpty) {
      _clearOrchestratorCache();
      return null;
    }
    final hasSameConfig = _cachedMediaOrchestrator != null &&
        identical(_cachedMediaClient, client) &&
        identical(_cachedMediaAuth, auth) &&
        _cachedMediaSenderId == senderId &&
        identical(_cachedMediaPicker, picker) &&
        identical(_cachedMediaRecorder, recorder);
    if (hasSameConfig) {
      return _cachedMediaOrchestrator;
    }
    final orchestrator = MessengerMediaSendOrchestrator(
      client: client,
      auth: auth,
      senderId: senderId,
      picker: picker,
      recorder: recorder,
    );
    _cachedMediaOrchestrator = orchestrator;
    _cachedMediaClient = client;
    _cachedMediaAuth = auth;
    _cachedMediaSenderId = senderId;
    _cachedMediaPicker = picker;
    _cachedMediaRecorder = recorder;
    return orchestrator;
  }

  void _clearOrchestratorCache() {
    _cachedMediaOrchestrator = null;
    _cachedMediaClient = null;
    _cachedMediaAuth = null;
    _cachedMediaSenderId = null;
    _cachedMediaPicker = null;
    _cachedMediaRecorder = null;
  }

  Future<void> _handleStartRecording(String? conversationId) async {
    final recordingKey =
        _conversationKey(conversationId ?? widget.selectedConversationId);
    if (recordingKey == null) {
      return;
    }
    final orchestrator = _buildOrchestrator();
    if (orchestrator == null) {
      widget.onToggleRecording();
      return;
    }
    if (_packageRecording || orchestrator.isRecording) {
      return;
    }
    try {
      await orchestrator.startVoiceRecording();
      if (!mounted) {
        return;
      }
      setState(() {
        _packageRecording = true;
        _recordingConversationId = recordingKey;
        _microphoneDeniedOnce = false;
      });
      _scheduleMobileThreadRefresh();
    } catch (error) {
      if (error is MessengerAudioRecordingException) {
        if (error.message == _microphonePermissionMessage) {
          if (_microphoneDeniedOnce) {
            await _maybeShowMicrophoneSettingsPrompt();
          } else {
            _microphoneDeniedOnce = true;
          }
          return;
        }
        widget.onMediaSendError?.call('record-start', error.message);
        return;
      }
      widget.onMediaSendError?.call('record-start', error);
    }
  }

  Future<void> _maybeShowMicrophoneSettingsPrompt() async {
    if (kIsWeb || !mounted) {
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _showMicrophoneSettingsPrompt(
        'Microphone access is required to record an audio. '
        'If iOS is not showing the permission prompt again, enable it in Settings.',
      );
      return;
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    await _showMicrophoneSettingsPrompt(
      'Microphone access is required to record an audio. '
      'Permission is set to "Don\'t ask again" on Android. Enable it in Settings.',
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

  Future<void> _handleFinishRecording(String? conversationId) async {
    final targetConversationId = conversationId ??
        _recordingConversationId ??
        widget.selectedConversationId;
    if (targetConversationId == null || targetConversationId.isEmpty) {
      return;
    }
    final orchestrator = _buildOrchestrator();
    if (orchestrator == null) {
      widget.onToggleRecording();
      return;
    }
    if (!orchestrator.isRecording && !_packageRecording) {
      return;
    }
    try {
      final picked = await orchestrator.finishVoiceRecording();
      if (!mounted) {
        return;
      }
      final finishKey = _conversationKey(targetConversationId);
      setState(() {
        _packageRecording = false;
        _recordingConversationId = null;
      });
      if (picked != null && finishKey != null) {
        _appendPendingMedia(finishKey, [picked]);
      }
      _scheduleMobileThreadRefresh();
    } catch (error) {
      if (mounted) {
        setState(() {
          _packageRecording = false;
          _recordingConversationId = null;
        });
      }
      widget.onMediaSendError?.call('record-stop', error);
    }
  }

  Future<void> _handleCancelRecording(String? conversationId) async {
    final targetConversationId = conversationId ??
        _recordingConversationId ??
        widget.selectedConversationId;
    if (targetConversationId == null || targetConversationId.isEmpty) {
      return;
    }
    final orchestrator = _buildOrchestrator();
    if (orchestrator == null) {
      widget.onToggleRecording();
      return;
    }
    if (!orchestrator.isRecording && !_packageRecording) {
      return;
    }
    try {
      await orchestrator.cancelVoiceRecording();
    } catch (error) {
      widget.onMediaSendError?.call('record-cancel', error);
    } finally {
      if (mounted) {
        setState(() {
          _packageRecording = false;
          _recordingConversationId = null;
        });
      }
      _scheduleMobileThreadRefresh();
    }
  }

  Future<void> _handleMediaPick({
    required MessengerMediaKind kind,
    required VoidCallback fallback,
  }) async {
    final orchestrator = _buildOrchestrator();
    final pickKey = _conversationKey(widget.selectedConversationId);
    if (orchestrator == null || pickKey == null) {
      fallback();
      return;
    }
    List<MessengerPickedMedia> picked;
    try {
      picked = await orchestrator.pickMediaMany(kind);
    } catch (error) {
      widget.onMediaSendError?.call('picker-${kind.name}', error);
      fallback();
      return;
    }
    if (picked.isEmpty) {
      return;
    }
    if (!mounted) {
      return;
    }
    final prepare = widget.onPreparePickedMedia;
    if (prepare != null) {
      picked = await prepare(context, kind, picked);
      if (picked.isEmpty || !mounted) {
        return;
      }
    }
    _appendPendingMedia(pickKey, picked);
    _scheduleMobileThreadRefresh();
  }

  Future<void> _handleSendPressed(String? conversationId) async {
    final selectionKey =
        _conversationKey(conversationId ?? widget.selectedConversationId);
    if (selectionKey == null) {
      return;
    }

    var pendingList = List<MessengerPickedMedia>.from(
      _pendingMediaByConversation[selectionKey] ?? const [],
    );
    var targetConversationId = selectionKey;

    final prepare = widget.prepareOutgoingConversation;
    if (prepare != null) {
      final resolved = await prepare(targetConversationId);
      if (resolved == null || resolved.trim().isEmpty) {
        widget.onMediaSendError?.call(
          'conversation',
          StateError(
            'Could not prepare conversation for outgoing message.',
          ),
        );
        return;
      }
      targetConversationId = resolved.trim();
      if (selectionKey != targetConversationId) {
        if (mounted) {
          setState(() {
            _pendingMediaByConversation.remove(selectionKey);
            if (pendingList.isNotEmpty) {
              _pendingMediaByConversation[targetConversationId] = pendingList;
            }
          });
        }
        pendingList = List<MessengerPickedMedia>.from(
          _pendingMediaByConversation[targetConversationId] ?? pendingList,
        );
      }
    }
    if (_mediaSendingConversationIds.contains(targetConversationId)) {
      return;
    }
    if (pendingList.isEmpty) {
      widget.onSend();
      return;
    }

    if (pendingAttachmentsOverLimit(pendingList)) {
      widget.onMediaSendError?.call(
        'attachments-limit',
        StateError('Attachments exceed the 25 MB combined limit.'),
      );
      return;
    }

    final orchestrator = _buildOrchestrator();
    if (orchestrator == null) {
      widget.onMediaSendError?.call(
        'media-config',
        StateError(
          'Media sending is not configured. '
          'Provide mediaChatClient, mediaChatAuth, and mediaSenderId.',
        ),
      );
      return;
    }

    final caption = widget.composerController.text.trim();
    final uploadSessionId =
        'pending-upload-${DateTime.now().microsecondsSinceEpoch}';
    final optimisticAttachments = pendingList
        .map(
          (item) => MessengerMessageAttachment(
            url: item.file.path,
            fileName: item.displayName,
            kind: messengerAttachmentKindFromMimeAndName(
              fileName: item.displayName,
              fallbackType: _toUiType(item.messageType),
            ),
          ),
        )
        .toList(growable: false);
    final optimistic = MessengerChatMessage(
      id: uploadSessionId,
      senderId: widget.currentUserId,
      senderLabel: widget.currentUserName,
      type: _toUiType(pendingList.first.messageType),
      content: pendingList.first.file.path,
      caption: caption.isEmpty ? null : caption,
      attachments: optimisticAttachments,
      createdAt: DateTime.now(),
      isUploading: true,
      uploadProgress: 0,
    );
    _upsertLocalMessage(targetConversationId, optimistic);
    widget.onMediaSendStart?.call(optimistic);
    if (mounted) {
      setState(() {
        _mediaSendingConversationIds.add(targetConversationId);
      });
      _scheduleMobileThreadRefresh();
    }
    final trimmedReplyId =
        widget.composerReplyDraft?.targetMessageId.trim() ?? '';
    final replyToMessageId = trimmedReplyId.isEmpty ? null : trimmedReplyId;

    try {
      final result = await orchestrator.sendPendingAttachments(
        conversationId: targetConversationId,
        pending: pendingList,
        caption: caption,
        replyToMessageId: replyToMessageId,
        onUploadProgress: (sentCount, progress) {
          _updateUploadProgress(
              targetConversationId, uploadSessionId, progress);
          widget.onMediaSendProgress?.call(uploadSessionId, progress);
        },
      );
      _removeLocalMessage(targetConversationId, uploadSessionId);

      if (result.ok) {
        final sentUiMessages =
            result.sentMessages.map(_toUiMessage).toList(growable: false);
        for (var i = 0; i < result.sentMessages.length; i++) {
          final sent = result.sentMessages[i];
          final sentUi = sentUiMessages[i];
          _upsertLocalMessage(targetConversationId, sentUi);
          widget.onMediaMessageSent?.call(sentUi);
          widget.onMediaMessageSentForConversation?.call(
            targetConversationId,
            sent,
          );
        }
        if (mounted) {
          _clearPendingMedia(targetConversationId);
          widget.composerController.clear();
          widget.onComposerReplyDraftChanged?.call(null);
          _scheduleMobileThreadRefresh();
        }
      } else {
        final remaining = pendingList.sublist(
          result.sentPendingCount.clamp(0, pendingList.length),
        );
        if (result.sentPendingCount == 0) {
          _upsertLocalMessage(
            targetConversationId,
            MessengerChatMessage(
              id: optimistic.id,
              senderId: optimistic.senderId,
              senderLabel: optimistic.senderLabel,
              type: optimistic.type,
              content: optimistic.content,
              caption: optimistic.caption,
              attachments: optimistic.attachments,
              createdAt: optimistic.createdAt,
              isDeleted: optimistic.isDeleted,
              deliveryStatus: optimistic.deliveryStatus,
              reactions: optimistic.reactions,
              isUploading: false,
              isUploadFailed: true,
              uploadProgress: null,
              senderAvatarUrl: optimistic.senderAvatarUrl,
              quotedReply: optimistic.quotedReply,
            ),
          );
        }
        if (mounted) {
          _setPendingMedia(targetConversationId, remaining);
          for (final sent in result.sentMessages) {
            final partialUi = _toUiMessage(sent);
            _upsertLocalMessage(targetConversationId, partialUi);
            widget.onMediaMessageSent?.call(partialUi);
            widget.onMediaMessageSentForConversation?.call(
              targetConversationId,
              sent,
            );
          }
          _scheduleMobileThreadRefresh();
        }
        widget.onMediaSendError?.call(
          uploadSessionId,
          StateError(result.error ?? 'Send failed'),
        );
      }
    } catch (error) {
      _updateUploadFailure(targetConversationId, uploadSessionId);
      widget.onMediaSendError?.call(uploadSessionId, error);
    } finally {
      if (mounted) {
        setState(() {
          _mediaSendingConversationIds.remove(targetConversationId);
        });
        _scheduleMobileThreadRefresh();
      }
    }
  }

  Future<void> _retryFailedUpload(
    String? conversationId,
    String failedMessageId,
  ) async {
    final key = _conversationKey(conversationId);
    if (key == null || _mediaSendingConversationIds.contains(key)) {
      return;
    }
    final local = _localMessagesByConversation[key] ?? const [];
    MessengerChatMessage? failed;
    for (final message in local) {
      if (message.id == failedMessageId && message.isUploadFailed) {
        failed = message;
        break;
      }
    }
    if (failed == null) {
      return;
    }

    final existingPending = List<MessengerPickedMedia>.from(
      _pendingMediaByConversation[key] ?? const [],
    );
    if (existingPending.isEmpty) {
      final rebuiltPending = _pendingMediaFromFailedMessage(failed);
      if (rebuiltPending.isNotEmpty) {
        _setPendingMedia(key, rebuiltPending);
      }
    }
    _removeLocalMessage(key, failedMessageId);
    await _handleSendPressed(key);
  }

  List<MessengerPickedMedia> _pendingMediaFromFailedMessage(
    MessengerChatMessage message,
  ) {
    if (message.attachments.isNotEmpty) {
      return message.attachments
          .map(
            (att) => MessengerPickedMedia(
              file: File(att.url),
              messageType: _toBackendType(message.type),
              displayName: att.fileName ?? _fileNameFromPath(att.url),
            ),
          )
          .toList(growable: false);
    }
    final path = message.content.trim();
    if (path.isEmpty) {
      return const [];
    }
    return [
      MessengerPickedMedia(
        file: File(path),
        messageType: _toBackendType(message.type),
        displayName: _fileNameFromPath(path),
      ),
    ];
  }

  void _upsertLocalMessage(
      String conversationId, MessengerChatMessage message) {
    if (!mounted) {
      return;
    }
    setState(() {
      final list = List<MessengerChatMessage>.from(
        _localMessagesByConversation[conversationId] ?? const [],
      );
      final index = list.indexWhere((item) => item.id == message.id);
      if (index == -1) {
        list.add(message);
      } else {
        list[index] = message;
      }
      _localMessagesByConversation[conversationId] = list;
    });
    _scheduleMobileThreadRefresh();
  }

  void _removeLocalMessage(String conversationId, String messageId) {
    if (!mounted) {
      return;
    }
    setState(() {
      final current = _localMessagesByConversation[conversationId];
      if (current == null || current.isEmpty) {
        return;
      }
      final next = current.where((item) => item.id != messageId).toList();
      if (next.isEmpty) {
        _localMessagesByConversation.remove(conversationId);
      } else {
        _localMessagesByConversation[conversationId] = next;
      }
    });
    _scheduleMobileThreadRefresh();
  }

  void _updateUploadProgress(
    String conversationId,
    String messageId,
    double progress,
  ) {
    final current = _localMessagesByConversation[conversationId];
    if (current == null || current.isEmpty || !mounted) {
      return;
    }
    final next = current
        .map(
          (item) => item.id == messageId
              ? MessengerChatMessage(
                  id: item.id,
                  senderId: item.senderId,
                  senderLabel: item.senderLabel,
                  type: item.type,
                  content: item.content,
                  caption: item.caption,
                  attachments: item.attachments,
                  createdAt: item.createdAt,
                  isDeleted: item.isDeleted,
                  deliveryStatus: item.deliveryStatus,
                  reactions: item.reactions,
                  isUploading: true,
                  isUploadFailed: false,
                  uploadProgress: progress,
                  senderAvatarUrl: item.senderAvatarUrl,
                  quotedReply: item.quotedReply,
                )
              : item,
        )
        .toList();
    setState(() {
      _localMessagesByConversation[conversationId] = next;
    });
    _scheduleMobileThreadRefresh();
  }

  void _updateUploadFailure(String conversationId, String messageId) {
    final current = _localMessagesByConversation[conversationId];
    if (current == null || current.isEmpty || !mounted) {
      return;
    }
    final next = current
        .map(
          (item) => item.id == messageId
              ? MessengerChatMessage(
                  id: item.id,
                  senderId: item.senderId,
                  senderLabel: item.senderLabel,
                  type: item.type,
                  content: item.content,
                  caption: item.caption,
                  attachments: item.attachments,
                  createdAt: item.createdAt,
                  isDeleted: item.isDeleted,
                  deliveryStatus: item.deliveryStatus,
                  reactions: item.reactions,
                  isUploading: false,
                  isUploadFailed: true,
                  uploadProgress: null,
                  senderAvatarUrl: item.senderAvatarUrl,
                  quotedReply: item.quotedReply,
                )
              : item,
        )
        .toList();
    setState(() {
      _localMessagesByConversation[conversationId] = next;
    });
    _scheduleMobileThreadRefresh();
  }

  String _tempMessageId(MessengerMediaKind kind) {
    return 'pending-${kind.name}-${DateTime.now().microsecondsSinceEpoch}';
  }

  List<MessengerMessageAttachment> _uiAttachmentsFromChatMessage(
    ChatMessage message,
  ) {
    return messengerAttachmentsFromChatMessage(
      message,
      fallbackType: _toUiType(message.type),
      mediaBaseOrigin: _mediaBaseOrigin,
    );
  }

  MessengerChatMessage _toUiMessage(ChatMessage message) {
    final body = message.content.trim();
    final deliveryStatus = message.senderId == widget.currentUserId
        ? messengerDeliveryStatusFor(
            message,
            currentUserId: widget.currentUserId,
          )
        : MessengerDeliveryStatus.none;
    final uiAttachments = _uiAttachmentsFromChatMessage(message);
    if (uiAttachments.isEmpty) {
      return MessengerChatMessage(
        id: message.id,
        senderId: message.senderId,
        senderLabel: message.senderId == widget.currentUserId
            ? widget.currentUserName
            : (message.sender?.name ?? message.senderId),
        type: _toUiType(message.type),
        content: body,
        createdAt: message.createdAt,
        deliveryStatus: deliveryStatus,
        quotedReply: _shellQuotedReply(message),
      );
    }
    final primary = uiAttachments.first;
    final primaryUrl = _resolveMediaUrl(primary.url);
    return MessengerChatMessage(
      id: message.id,
      senderId: message.senderId,
      senderLabel: message.senderId == widget.currentUserId
          ? widget.currentUserName
          : (message.sender?.name ?? message.senderId),
      type: _toUiType(message.type),
      content: primaryUrl.isNotEmpty ? primaryUrl : _resolveMediaUrl(body),
      caption: body.isNotEmpty ? body : null,
      attachments: uiAttachments,
      createdAt: message.createdAt,
      deliveryStatus: deliveryStatus,
      quotedReply: _shellQuotedReply(message),
    );
  }

  MessengerQuotedMessage? _shellQuotedReply(ChatMessage message) {
    final r = message.replyTo;
    if (r == null) {
      return null;
    }
    final id = r.id.trim();
    if (id.isEmpty) {
      return null;
    }
    final label = r.sender?.name?.trim();
    return MessengerQuotedMessage(
      messageId: id,
      senderLabel: label != null && label.isNotEmpty ? label : r.senderId,
      preview: _shellReplyToPreview(r),
      messageType: _toUiType(r.type),
    );
  }

  String _shellReplyToPreview(ReplyToMessage r) {
    final c = r.content.trim();
    if (c.isNotEmpty) {
      return c.length > 80 ? '${c.substring(0, 79)}…' : c;
    }
    switch (r.type) {
      case MessageType.image:
        return 'Photo';
      case MessageType.video:
        return 'Video';
      case MessageType.voice:
        return 'Voice message';
      case MessageType.file:
        return 'File';
      case MessageType.text:
      case MessageType.link:
      case MessageType.other:
        return 'Message';
    }
  }

  MessengerMessageType _toUiType(MessageType type) {
    switch (type) {
      case MessageType.image:
        return MessengerMessageType.image;
      case MessageType.voice:
        return MessengerMessageType.voice;
      case MessageType.video:
        return MessengerMessageType.video;
      case MessageType.file:
        return MessengerMessageType.file;
      case MessageType.text:
      case MessageType.link:
      case MessageType.other:
        return MessengerMessageType.text;
    }
  }

  MessageType _toBackendType(MessengerMessageType type) {
    switch (type) {
      case MessengerMessageType.image:
        return MessageType.image;
      case MessengerMessageType.voice:
        return MessageType.voice;
      case MessengerMessageType.video:
        return MessageType.video;
      case MessengerMessageType.file:
        return MessageType.file;
      case MessengerMessageType.text:
        return MessageType.text;
    }
  }

  String _fileNameFromPath(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) {
      return 'attachment';
    }
    final normalized = trimmed.replaceAll('\\', '/');
    final segments = normalized.split('/');
    return segments.isEmpty || segments.last.trim().isEmpty
        ? 'attachment'
        : segments.last.trim();
  }

  MessengerMediaKind _mediaKindForMessageType(MessageType type) {
    switch (type) {
      case MessageType.image:
        return MessengerMediaKind.image;
      case MessageType.voice:
        return MessengerMediaKind.voice;
      case MessageType.video:
        return MessengerMediaKind.video;
      case MessageType.file:
      case MessageType.text:
      case MessageType.link:
      case MessageType.other:
        return MessengerMediaKind.file;
    }
  }

  String? _conversationIdForUser(String userId) {
    final uid = userId.trim();
    for (final conversation in widget.conversations) {
      if (conversation.peerUsers.any((peer) => peer.id.trim() == uid)) {
        return conversation.id.trim();
      }
    }
    return null;
  }

  bool _conversationIncludesUser(String conversationId, String userId) {
    final conversation = _conversationForShellId(conversationId);
    if (conversation == null) {
      return false;
    }
    final uid = userId.trim();
    if (uid.isEmpty) {
      return false;
    }
    return conversation.peerUsers.any((peer) => peer.id.trim() == uid);
  }

  /// After [onOpenDirectChat], prefer host [selectedConversationId] when it
  /// changed, already maps to [user], or is the existing DM for [user].
  ///
  /// When the DM was already selected before open, selection is unchanged —
  /// still return that id so the mobile thread route is pushed (re-open).
  String? _resolveMobileOpenDirectRouteId({
    required String? beforeSelectedId,
    required MessengerUser user,
  }) {
    final selected = widget.selectedConversationId?.trim();
    final peerConversationId = _conversationIdForUser(user.id);
    final userId = user.id.trim();

    if (selected != null && selected.isNotEmpty) {
      final selectionChanged =
          !_conversationIdsEqual(selected, beforeSelectedId);
      final selectionMatchesUser = _conversationIncludesUser(selected, userId);
      if (selectionChanged || selectionMatchesUser) {
        return selected;
      }
      // Already on this conversation (e.g. re-open from + New). Peer id lookup
      // can miss when the picker uses platform ids and peers use chat ids.
      if (beforeSelectedId != null &&
          beforeSelectedId.isNotEmpty &&
          _conversationIdsEqual(selected, beforeSelectedId)) {
        return selected;
      }
    }
    return peerConversationId;
  }

  /// After group-create callbacks, only open a thread when the host moved
  /// selection away from [beforeSelectedId].
  String? _resolveMobileCreateGroupRouteId(String? beforeSelectedId) {
    final selected = widget.selectedConversationId?.trim();
    if (selected == null || selected.isEmpty) {
      return null;
    }
    if (_conversationIdsEqual(selected, beforeSelectedId)) {
      return null;
    }
    return selected;
  }

  bool _conversationIdsEqual(String? a, String? b) {
    if (a == null || b == null) {
      return false;
    }
    return a.trim() == b.trim();
  }

  MessengerConversation? _conversationForShellId(String? id) {
    if (id == null || id.trim().isEmpty) {
      return null;
    }
    final t = id.trim();
    for (final c in widget.conversations) {
      if (c.id.trim() == t) {
        return c;
      }
    }
    return null;
  }

  Future<void> _runOpenDirectChat(MessengerUser user) async {
    try {
      await widget.onOpenDirectChat(user);
    } finally {
      if (mounted) {
        setState(() => _openingDirectUserId = '');
      }
    }
  }

  Future<void> _runCreateGroupSelected(
    List<MessengerUser> selectedUsers,
  ) async {
    final createGroup = widget.onCreateGroupSelected;
    if (createGroup == null) {
      return;
    }
    await createGroup(selectedUsers);
  }

  Future<void> _runCreateGroupRequested(
    MessengerGroupCreateRequest request,
  ) async {
    final createGroup = widget.onCreateGroupRequested;
    if (createGroup == null) {
      return;
    }
    await createGroup(request);
  }

  Future<void> _mobileOpenDirectChatAndShowThread(MessengerUser user) async {
    final beforeSelectedId = widget.selectedConversationId?.trim();
    setState(() => _openingDirectUserId = user.id);
    try {
      await _runOpenDirectChat(user);
    } catch (_) {
      // Host already surfaced the error; do not push a thread route.
      return;
    }
    if (!mounted) {
      return;
    }
    await _waitUntilPostFrame();
    if (!mounted) {
      return;
    }
    final idForRoute = _resolveMobileOpenDirectRouteId(
      beforeSelectedId: beforeSelectedId,
      user: user,
    );
    if (idForRoute == null || idForRoute.trim().isEmpty) {
      return;
    }
    await _openThreadRouteInternal(
      context,
      themeData: _resolvedThemeData(context),
      fallbackConversationId: idForRoute,
      forceLoading: true,
    );
  }

  Future<void> _mobileCreateGroupAndShowThread(
    List<MessengerUser> selectedUsers,
  ) async {
    final beforeSelectedId = widget.selectedConversationId?.trim();
    try {
      await _runCreateGroupSelected(selectedUsers);
    } catch (_) {
      return;
    }
    if (!mounted) {
      return;
    }
    await _waitUntilPostFrame();
    if (!mounted) {
      return;
    }
    final idForRoute = _resolveMobileCreateGroupRouteId(beforeSelectedId);
    if (idForRoute == null) {
      return;
    }
    await _openThreadRouteInternal(
      context,
      themeData: _resolvedThemeData(context),
      fallbackConversationId: idForRoute,
      forceLoading: true,
    );
  }

  Future<void> _mobileCreateNamedGroupAndShowThread(
    MessengerGroupCreateRequest request,
  ) async {
    final beforeSelectedId = widget.selectedConversationId?.trim();
    try {
      await _runCreateGroupRequested(request);
    } catch (_) {
      return;
    }
    if (!mounted) {
      return;
    }
    await _waitUntilPostFrame();
    if (!mounted) {
      return;
    }
    final idForRoute = _resolveMobileCreateGroupRouteId(beforeSelectedId);
    if (idForRoute == null) {
      return;
    }
    await _openThreadRouteInternal(
      context,
      themeData: _resolvedThemeData(context),
      fallbackConversationId: idForRoute,
      forceLoading: true,
    );
  }

  Future<void> _runSelectConversation(String conversationId) async {
    final id = conversationId.trim();
    if (id.isNotEmpty) {
      setState(() => _openingConversationId = id);
    }
    try {
      await widget.onSelectConversation(conversationId);
    } catch (_) {
      // Keep navigation smooth; host callback should surface failures.
    } finally {
      if (mounted && _openingConversationId == id) {
        setState(() => _openingConversationId = '');
      }
    }
  }

  /// Prefer the in-flight shell open id; fall back to the host loading id.
  String get _resolvedOpeningConversationId {
    final local = _openingConversationId.trim();
    if (local.isNotEmpty) {
      return local;
    }
    return widget.loadingConversationId?.trim() ?? '';
  }

  MessengerThemeData _resolvedThemeData(BuildContext context) {
    return widget.theme ?? MessengerTheme.of(context);
  }

  bool get _shouldShowEmptyInboxSlot =>
      widget.conversations.isEmpty &&
      (widget.emptyInboxBuilder != null ||
          widget.suggestedPeopleBuilder != null);

  Widget _emptyInboxPaneLoadingBody(BuildContext context) {
    return widget.suggestedPaneLoadingBuilder?.call(context) ??
        widget.conversationListLoadingBuilder?.call(context) ??
        const MessengerDefaultInlineLoading();
  }

  Widget _buildEmptyInboxPaneLoading({required bool isMobile}) {
    final loadingBody = _emptyInboxPaneLoadingBody(context);
    if (isMobile) {
      return ColoredBox(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: loadingBody,
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: loadingBody,
    );
  }

  Future<void> _desktopOpenDirectChat(MessengerUser user) async {
    setState(() => _openingDirectUserId = user.id);
    try {
      await widget.onOpenDirectChat(user);
    } finally {
      if (mounted) {
        setState(() => _openingDirectUserId = '');
      }
    }
  }

  Widget _buildEmptyInboxPaneContent({required bool isMobile}) {
    if (widget.emptyInboxBuilder != null) {
      return ColoredBox(
        color: Colors.white,
        child: widget.emptyInboxBuilder!(context),
      );
    }

    final suggestedList = widget.suggestedUsers ?? widget.users;
    Widget suggestedBody = widget.suggestedPeopleBuilder!(
      context,
      suggestedList,
      isMobile ? _mobileOpenDirectChatAndShowThread : _desktopOpenDirectChat,
    );
    if (widget.suggestedDirectory != null) {
      suggestedBody = MessengerSuggestedDirectoryScope(
        directory: widget.suggestedDirectory,
        child: suggestedBody,
      );
    }
    return MessengerListSearchChrome.resolve(
      context,
      searchFieldBackgroundColor: widget.searchFieldBackgroundColor,
      searchIconColor: widget.searchIconColor,
      searchHintTextStyle: widget.searchHintTextStyle,
      searchFieldContentPadding: widget.searchFieldContentPadding,
      searchFieldBorderRadius: widget.searchFieldBorderRadius,
      searchInputTextStyle: widget.searchInputTextStyle,
      child: ColoredBox(
        color: Colors.white,
        child: suggestedBody,
      ),
    );
  }

  Widget _buildEmptyInboxPane({required bool isMobile}) {
    if (widget.isListPaneRefreshing) {
      return _buildEmptyInboxPaneLoading(isMobile: isMobile);
    }
    return _buildEmptyInboxPaneContent(isMobile: isMobile);
  }

  List<MessengerUser> _sortedUsersForStartNewChatSheet() {
    final source = widget.startNewChatUsers ?? widget.users;
    final sorted = [...source]..sort((a, b) {
        if (a.isOnline == b.isOnline) {
          return a.username.toLowerCase().compareTo(b.username.toLowerCase());
        }
        return a.isOnline ? -1 : 1;
      });
    return sorted;
  }

  MessengerStartNewChatSheetLiveData _buildStartNewChatSheetLiveData() {
    final d = widget.startNewChatDirectory;
    return MessengerStartNewChatSheetLiveData(
      sortedUsers: _sortedUsersForStartNewChatSheet(),
      isUsersLoading: widget.startNewChatUsersLoading,
      openingDirectUserId: _openingDirectUserId,
      isCreatingGroup: widget.isCreatingGroup,
      directoryHasMore: d?.hasMore ?? false,
      directoryLoadingMore: d?.isLoadingMore ?? false,
    );
  }

  Future<void> _openStartNewChat(
    BuildContext context, {
    required MessengerStartNewChatMode mode,
  }) async {
    final listState = _conversationListKey.currentState;
    if (listState != null && !_shouldShowEmptyInboxSlot) {
      return listState.presentStartNewChat(context, mode: mode);
    }
    return _presentStartNewChatStandalone(context, mode: mode);
  }

  Future<void> _presentStartNewChatStandalone(
    BuildContext context, {
    required MessengerStartNewChatMode mode,
  }) async {
    final theme = MessengerTheme.of(context);
    final searchBg =
        widget.searchFieldBackgroundColor ?? const Color(0xFFF3F4F6);
    final searchIconColor = widget.searchIconColor ?? theme.mutedText;
    final searchHintStyle =
        widget.searchHintTextStyle ?? TextStyle(color: theme.mutedText);
    final searchContentPadding = widget.searchFieldContentPadding;
    final searchRadius = widget.searchFieldBorderRadius ?? 12;
    final topSafeInset =
        MediaQueryData.fromView(View.of(context)).padding.top;
    final isMobile =
        MediaQuery.sizeOf(context).width < widget.desktopBreakpoint;

    // Match the conversation-list mobile path so empty-inbox / host presenters
    // still push the thread after create or select.
    final Future<void> Function(MessengerUser user) openDirect = isMobile
        ? _mobileOpenDirectChatAndShowThread
        : _desktopOpenDirectChat;
    final Future<void> Function(List<MessengerUser> users)? createGroupSelected =
        widget.onCreateGroupSelected == null
            ? null
            : (isMobile
                ? _mobileCreateGroupAndShowThread
                : _runCreateGroupSelected);
    final Future<void> Function(MessengerGroupCreateRequest request)?
        createGroupRequested = widget.onCreateGroupRequested == null
            ? null
            : (isMobile
                ? _mobileCreateNamedGroupAndShowThread
                : _runCreateGroupRequested);

    widget.startNewChatDirectory?.onSearchQueryDebounced?.call('');

    _startNewChatSheetLive?.dispose();
    final sheetLive = ValueNotifier(_buildStartNewChatSheetLiveData());
    _startNewChatSheetLive = sheetLive;

    Widget buildPicker() {
      return MessengerStartNewChatPicker(
        sheetLive: sheetLive,
        topSafeInset: topSafeInset,
        searchBackgroundColor: searchBg,
        searchIconColor: searchIconColor,
        searchHintStyle: searchHintStyle,
        searchContentPadding: searchContentPadding,
        searchBorderRadius: searchRadius,
        searchInputTextStyle: widget.searchInputTextStyle,
        searchHintText: widget.searchHintText,
        emptyUsersBuilder: widget.emptyUsersBuilder,
        emptyUsersMessage: widget.emptyUsersMessage,
        onOpenDirectChat: openDirect,
        onCreateGroupSelected: createGroupSelected,
        onCreateGroupRequested: createGroupRequested,
        groupNameInputBehavior: widget.groupNameInputBehavior,
        groupNameFieldLabelText: widget.groupNameFieldLabelText,
        groupNameFieldHintText: widget.groupNameFieldHintText,
        groupNameRequiredErrorText: widget.groupNameRequiredErrorText,
        defaultGroupNameWhenEmpty: widget.defaultGroupNameWhenEmpty,
        groupMinSelectionCount: widget.groupMinSelectionCount,
        startNewChatDirectory: widget.startNewChatDirectory,
        initialMode: mode,
        groupSelectionListMode: widget.groupSelectionListMode,
        userItemBuilder: widget.startNewChatUserItemBuilder,
        selectedUsersSectionBuilder: widget.selectedUsersSectionBuilder,
      );
    }

    try {
      await presentMessengerStartNewChat(
        context: context,
        mode: mode,
        buildPicker: buildPicker,
        onOpenDirectChat: openDirect,
        onCreateGroupRequested: createGroupRequested,
        onCreateGroupSelected: createGroupSelected,
        presenter: widget.startNewChatPresenter,
        topSafeInset: topSafeInset,
      );
    } finally {
      widget.startNewChatDirectory?.onSearchQueryDebounced?.call('');
      if (identical(_startNewChatSheetLive, sheetLive)) {
        _startNewChatSheetLive = null;
      }
    }
  }

  Widget _buildDesktopConversationPane() {
    if (_shouldShowEmptyInboxSlot) {
      return _buildEmptyInboxPane(isMobile: false);
    }
    return MessengerConversationList(
      key: _conversationListKey,
      isMobile: false,
      currentUserId: widget.currentUserId,
      currentPlatformUserId: widget.currentPlatformUserId,
      currentUserName: widget.currentUserName,
      conversations: widget.conversations,
      users: widget.users,
      selectedConversationId: widget.selectedConversationId,
      openingDirectUserId: _openingDirectUserId,
      openingConversationId: _resolvedOpeningConversationId,
      onRefresh: widget.onRefresh,
      enablePullToRefresh: widget.enablePullToRefresh,
      isConversationListLoading: widget.isListPaneRefreshing,
      conversationListLoadingBuilder: widget.conversationListLoadingBuilder,
      onLogout: _handleLogout,
      onOpenDirectChat: (user) async {
        setState(() => _openingDirectUserId = user.id);
        await widget.onOpenDirectChat(user);
        if (mounted) {
          setState(() => _openingDirectUserId = '');
        }
        return;
      },
      onCreateGroupSelected: widget.onCreateGroupSelected,
      onCreateGroupRequested: widget.onCreateGroupRequested,
      isCreatingGroup: widget.isCreatingGroup,
      groupNameInputBehavior: widget.groupNameInputBehavior,
      groupNameFieldLabelText: widget.groupNameFieldLabelText,
      groupNameFieldHintText: widget.groupNameFieldHintText,
      groupNameRequiredErrorText: widget.groupNameRequiredErrorText,
      groupMinSelectionCount: widget.groupMinSelectionCount,
      defaultGroupNameWhenEmpty: widget.defaultGroupNameWhenEmpty,
      onSelectConversation: _runSelectConversation,
      searchVisibility: widget.searchVisibility,
      conversationSearchController: widget.conversationSearchController,
      searchThreshold: widget.searchThreshold,
      searchHintText: widget.searchHintText,
      searchInputTextStyle: widget.searchInputTextStyle,
      searchHintTextStyle: widget.searchHintTextStyle,
      searchFieldBackgroundColor: widget.searchFieldBackgroundColor,
      searchFieldContentPadding: widget.searchFieldContentPadding,
      searchIconColor: widget.searchIconColor,
      searchFieldBorderRadius: widget.searchFieldBorderRadius,
      emptyUsersMessage: widget.emptyUsersMessage,
      emptyConversationsMessage: widget.emptyConversationsMessage,
      conversationSearchNoResultsMessage:
          widget.conversationSearchNoResultsMessage,
      emptyUsersBuilder: widget.emptyUsersBuilder,
      emptyConversationsBuilder: widget.emptyConversationsBuilder,
      conversationSearchNoResultsBuilder:
          widget.conversationSearchNoResultsBuilder,
      showStartChatFab: widget.showStartChatFab,
      showHeaderEditButton: widget.showHeaderEditButton,
      showHeaderTitle: widget.showHeaderTitle,
      showHeaderComposeButton: widget.showHeaderComposeButton,
      startNewChatEmptyBuilder: widget.startNewChatEmptyBuilder,
      startNewChatUsersLoading: widget.startNewChatUsersLoading,
      startNewChatUsers: widget.startNewChatUsers,
      startNewChatDirectory: widget.startNewChatDirectory,
      startNewChatPresenter: widget.startNewChatPresenter,
      groupSelectionListMode: widget.groupSelectionListMode,
      startNewChatUserItemBuilder: widget.startNewChatUserItemBuilder,
      selectedUsersSectionBuilder: widget.selectedUsersSectionBuilder,
      fabBackgroundColor: widget.fabBackgroundColor,
      fabForegroundColor: widget.fabForegroundColor,
      fabIcon: widget.fabIcon,
      fabHeroTag: widget.fabHeroTag,
      userListPadding: widget.userListPadding,
      userListItemSpacing: widget.userListItemSpacing,
      userListItemStyle: widget.userListItemStyle,
      userListItemBuilder: widget.userListItemBuilder,
      showAvailablePeopleOnMobileInbox:
          widget.showAvailablePeopleOnMobileInbox,
      availablePeopleUsers: widget.availablePeopleUsers,
      conversationSectionHeaderBuilder:
          widget.conversationSectionHeaderBuilder,
      availablePeopleSectionHeaderBuilder:
          widget.availablePeopleSectionHeaderBuilder,
      availablePeopleItemBuilder: widget.availablePeopleItemBuilder,
      availablePeopleEmptyMessage: widget.availablePeopleEmptyMessage,
    );
  }

  Widget _buildMobileConversationPane() {
    if (_shouldShowEmptyInboxSlot) {
      return _buildEmptyInboxPane(isMobile: true);
    }
    return MessengerConversationList(
      key: _conversationListKey,
      isMobile: true,
      currentUserId: widget.currentUserId,
      currentPlatformUserId: widget.currentPlatformUserId,
      currentUserName: widget.currentUserName,
      conversations: widget.conversations,
      users: widget.users,
      selectedConversationId: widget.selectedConversationId,
      openingDirectUserId: _openingDirectUserId,
      openingConversationId: _resolvedOpeningConversationId,
      onRefresh: widget.onRefresh,
      enablePullToRefresh: widget.enablePullToRefresh,
      isConversationListLoading: widget.isListPaneRefreshing,
      conversationListLoadingBuilder: widget.conversationListLoadingBuilder,
      onLogout: _handleLogout,
      onOpenDirectChat: _mobileOpenDirectChatAndShowThread,
      onCreateGroupSelected: widget.onCreateGroupSelected == null
          ? null
          : _mobileCreateGroupAndShowThread,
      onCreateGroupRequested: widget.onCreateGroupRequested == null
          ? null
          : _mobileCreateNamedGroupAndShowThread,
      isCreatingGroup: widget.isCreatingGroup,
      groupNameInputBehavior: widget.groupNameInputBehavior,
      groupNameFieldLabelText: widget.groupNameFieldLabelText,
      groupNameFieldHintText: widget.groupNameFieldHintText,
      groupNameRequiredErrorText: widget.groupNameRequiredErrorText,
      groupMinSelectionCount: widget.groupMinSelectionCount,
      defaultGroupNameWhenEmpty: widget.defaultGroupNameWhenEmpty,
      onSelectConversation: (conversationId) async {
        // Keep the row spinner visible through select + mobile thread push.
        final id = conversationId.trim();
        if (id.isNotEmpty) {
          setState(() => _openingConversationId = id);
        }
        try {
          await widget.onSelectConversation(conversationId);
          if (!mounted) {
            return;
          }
          await _openThreadRouteInternal(
            context,
            themeData: _resolvedThemeData(context),
            fallbackConversationId: conversationId,
            forceLoading: true,
          );
        } catch (_) {
          // Keep navigation smooth; host callback should surface failures.
        } finally {
          if (mounted && _openingConversationId == id) {
            setState(() => _openingConversationId = '');
          }
        }
      },
      searchVisibility: widget.searchVisibility,
      conversationSearchController: widget.conversationSearchController,
      searchThreshold: widget.searchThreshold,
      searchHintText: widget.searchHintText,
      searchInputTextStyle: widget.searchInputTextStyle,
      searchHintTextStyle: widget.searchHintTextStyle,
      searchFieldBackgroundColor: widget.searchFieldBackgroundColor,
      searchFieldContentPadding: widget.searchFieldContentPadding,
      searchIconColor: widget.searchIconColor,
      searchFieldBorderRadius: widget.searchFieldBorderRadius,
      emptyUsersMessage: widget.emptyUsersMessage,
      emptyConversationsMessage: widget.emptyConversationsMessage,
      conversationSearchNoResultsMessage:
          widget.conversationSearchNoResultsMessage,
      emptyUsersBuilder: widget.emptyUsersBuilder,
      emptyConversationsBuilder: widget.emptyConversationsBuilder,
      conversationSearchNoResultsBuilder:
          widget.conversationSearchNoResultsBuilder,
      showStartChatFab: widget.showStartChatFab,
      showHeaderEditButton: widget.showHeaderEditButton,
      showHeaderTitle: widget.showHeaderTitle,
      showHeaderComposeButton: widget.showHeaderComposeButton,
      startNewChatEmptyBuilder: widget.startNewChatEmptyBuilder,
      startNewChatUsersLoading: widget.startNewChatUsersLoading,
      startNewChatUsers: widget.startNewChatUsers,
      startNewChatDirectory: widget.startNewChatDirectory,
      startNewChatPresenter: widget.startNewChatPresenter,
      groupSelectionListMode: widget.groupSelectionListMode,
      startNewChatUserItemBuilder: widget.startNewChatUserItemBuilder,
      selectedUsersSectionBuilder: widget.selectedUsersSectionBuilder,
      fabBackgroundColor: widget.fabBackgroundColor,
      fabForegroundColor: widget.fabForegroundColor,
      fabIcon: widget.fabIcon,
      fabHeroTag: widget.fabHeroTag,
      userListPadding: widget.userListPadding,
      userListItemSpacing: widget.userListItemSpacing,
      userListItemStyle: widget.userListItemStyle,
      userListItemBuilder: widget.userListItemBuilder,
      showAvailablePeopleOnMobileInbox:
          widget.showAvailablePeopleOnMobileInbox,
      availablePeopleUsers: widget.availablePeopleUsers,
      conversationSectionHeaderBuilder:
          widget.conversationSectionHeaderBuilder,
      availablePeopleSectionHeaderBuilder:
          widget.availablePeopleSectionHeaderBuilder,
      availablePeopleItemBuilder: widget.availablePeopleItemBuilder,
      availablePeopleEmptyMessage: widget.availablePeopleEmptyMessage,
    );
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

    final scoped = MessengerMediaCacheScope(
      cache: _mediaCache,
      staticHeaders: _resolvedStaticMediaHeaders,
      headersForUrl: widget.mediaCacheHeadersForUrl,
      mediaBaseOrigin: _mediaBaseOrigin,
      child: shell,
    );

    if (widget.theme == null) {
      return scoped;
    }

    return MessengerTheme(data: widget.theme!, child: scoped);
  }
}

part of '../messenger_chat_shell.dart';

extension _MessengerChatShellLayout on _MessengerChatShellState {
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
        _pendingMediaStore.isSending(pendingMediaKey);
    final isPackageRecording =
        _recordingController.isPackageRecordingForConversation(
      selectedConversationId,
    );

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
        unawaited(
          _outgoingMediaSender.handleSendPressed(
            host: _outgoingMediaHost(),
            conversationId: selectedConversationId,
          ),
        );
      },
      onPickImage: () {
        unawaited(
          _outgoingMediaSender.handleMediaPick(
            context: context,
            host: _outgoingMediaHost(),
            kind: MessengerMediaKind.image,
            fallback: widget.onPickImage,
          ),
        );
      },
      onPickAudio: () {
        unawaited(
          _outgoingMediaSender.handleMediaPick(
            context: context,
            host: _outgoingMediaHost(),
            kind: MessengerMediaKind.voice,
            fallback: widget.onPickAudio,
          ),
        );
      },
      onStartRecording: () {
        unawaited(
          _recordingController.handleStartRecording(
            selectedConversationId ?? widget.selectedConversationId,
          ),
        );
      },
      onFinishRecording: () {
        unawaited(
          _recordingController.handleFinishRecording(
            selectedConversationId,
            fallbackSelectedConversationId: widget.selectedConversationId,
          ),
        );
      },
      onCancelRecording: () {
        unawaited(
          _recordingController.handleCancelRecording(
            selectedConversationId,
            fallbackSelectedConversationId: widget.selectedConversationId,
          ),
        );
      },
      onToggleRecording: widget.onToggleRecording,
      onPickCamera: widget.onPickCamera == null
          ? null
          : () {
              unawaited(
                _outgoingMediaSender.handleMediaPick(
                  context: context,
                  host: _outgoingMediaHost(),
                  kind: MessengerMediaKind.camera,
                  fallback: widget.onPickCamera!,
                ),
              );
            },
      onPickVideo: widget.onPickVideo == null
          ? null
          : () {
              unawaited(
                _outgoingMediaSender.handleMediaPick(
                  context: context,
                  host: _outgoingMediaHost(),
                  kind: MessengerMediaKind.video,
                  fallback: widget.onPickVideo!,
                ),
              );
            },
      onPickDocument: widget.onPickDocument == null
          ? null
          : () {
              unawaited(
                _outgoingMediaSender.handleMediaPick(
                  context: context,
                  host: _outgoingMediaHost(),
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
        await _outgoingMediaSender.retryFailedUpload(
          host: _outgoingMediaHost(),
          conversationId: selectedConversationId,
          failedMessageId: messageId,
        );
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
        _updateState(() => _openingDirectUserId = user.id);
        await widget.onOpenDirectChat(user);
        if (mounted) {
          _updateState(() => _openingDirectUserId = '');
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
          _updateState(() => _openingConversationId = id);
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
            _updateState(() => _openingConversationId = '');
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
}

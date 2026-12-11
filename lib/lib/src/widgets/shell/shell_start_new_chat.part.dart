part of '../messenger_chat_shell.dart';

extension _MessengerChatShellStartNewChat on _MessengerChatShellState {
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
}

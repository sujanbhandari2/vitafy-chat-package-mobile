part of '../messenger_chat_shell.dart';

extension _MessengerChatShellMobileRouting on _MessengerChatShellState {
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
          thread = MessengerVoiceTranscriptionScope(
            enabled: widget.enableVoiceTranscription,
            conversationId: widget.selectedConversationId ??
                fallbackConversationId?.trim(),
            fetcher: widget.fetchVoiceTranscription,
            cache: _voiceTranscriptionCache,
            child: MessengerMediaCacheScope(
              cache: _mediaCache,
              staticHeaders: _resolvedStaticMediaHeaders,
              headersForUrl: widget.mediaCacheHeadersForUrl,
              mediaBaseOrigin: _mediaBaseOrigin,
              child: thread,
            ),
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
        _updateState(() => _openingDirectUserId = '');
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
    _updateState(() => _openingDirectUserId = user.id);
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
      _updateState(() => _openingConversationId = id);
    }
    try {
      await widget.onSelectConversation(conversationId);
    } catch (_) {
      // Keep navigation smooth; host callback should surface failures.
    } finally {
      if (mounted && _openingConversationId == id) {
        _updateState(() => _openingConversationId = '');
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
  Future<void> _desktopOpenDirectChat(MessengerUser user) async {
    _updateState(() => _openingDirectUserId = user.id);
    try {
      await widget.onOpenDirectChat(user);
    } finally {
      if (mounted) {
        _updateState(() => _openingDirectUserId = '');
      }
    }
  }
}

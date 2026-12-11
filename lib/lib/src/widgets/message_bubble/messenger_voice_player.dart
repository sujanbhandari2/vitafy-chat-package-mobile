import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../media/messenger_media_cache_scope.dart';
import '../../utils/messenger_media_url.dart';

class MessengerVoicePlayer extends StatefulWidget {
  const MessengerVoicePlayer({
    super.key,
    required this.source,
    this.preferDeviceFile = false,
    required this.iconColor,
    required this.waveformActiveColor,
    required this.waveformInactiveColor,
  });

  final String source;
  final bool preferDeviceFile;
  final Color iconColor;
  final Color waveformActiveColor;
  final Color waveformInactiveColor;

  @override
  State<MessengerVoicePlayer> createState() => MessengerVoicePlayerState();
}

/// Logical playback stage for [MessengerVoicePlayer]. Combines audio-player
/// transport state with our own loading/error tracking so the UI can show a
/// spinner and disable controls until the source is ready.
enum VoicePlaybackStage {
  /// Initial state: source has not been primed yet, or is currently priming.
  loading,

  /// Source is primed and ready; playback has not started.
  ready,

  /// Currently playing audio.
  playing,

  /// User paused playback.
  paused,

  /// Playback reached the end.
  completed,

  /// Source could not be primed or played.
  error,
}

class MessengerVoicePlayerState extends State<MessengerVoicePlayer> {
  /// Total wall-clock time we wait for duration metadata before allowing
  /// playback controls while the duration label still shows a loading
  /// indicator (never `00:00` as a fake placeholder).
  static const Duration _maxLoadingWindow = Duration(seconds: 30);

  late final AudioPlayer _player;
  VoicePlaybackStage _stage = VoicePlaybackStage.loading;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  String? _primedSource;
  String? _playbackError;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<void>? _completeSub;
  Timer? _loadingFallbackTimer;

  /// True while a play/pause/prime operation is in flight. Prevents duplicate
  /// taps from racing and putting the player into an inconsistent state.
  bool _busy = false;

  /// If the user tapped the play button while the bubble was still loading,
  /// we remember that intent and auto-start playback the moment the audio is
  /// truly ready (duration available + source primed). Tapping again while
  /// loading cancels the queued auto-play.
  bool _autoPlayWhenReady = false;

  /// Tracks the most recent prime request so stale results from older sources
  /// (after [didUpdateWidget]) cannot overwrite newer state.
  int _primeToken = 0;

  bool get _hasKnownDuration => _duration > Duration.zero;

  static const List<double> _waveformHeights = [
    4,
    9,
    6,
    13,
    8,
    14,
    5,
    11,
    7,
    15,
    6,
    12,
    8,
    14,
    5,
    10,
    7,
    13,
    6,
    11,
    8,
    12,
    6,
    9,
  ];

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    // Keep buffered data + the prepared source between plays. The default
    // [ReleaseMode.release] tears the MediaPlayer down after completion, which
    // causes replay to silently re-download the file and triggers the
    // reset/release/prepareAsync loops seen in Android logs.
    unawaited(_player.setReleaseMode(ReleaseMode.stop));
    _stateSub = _player.onPlayerStateChanged.listen(_handlePlayerState);
    _durationSub = _player.onDurationChanged.listen((duration) {
      if (!mounted || duration <= Duration.zero) {
        return;
      }
      setState(() {
        _duration = duration;
      });
      // Duration arriving from the stream is the most reliable "ready" signal
      // for large network audio (some platforms only emit it after the prepared
      // event). Only flip out of loading once we actually have metadata.
      if (_primedSource != null && _stage == VoicePlaybackStage.loading) {
        _markReady();
      }
    });
    _positionSub = _player.onPositionChanged.listen((position) {
      if (!mounted) {
        return;
      }
      final clamped = _duration == Duration.zero || position <= _duration
          ? position
          : _duration;
      setState(() => _position = clamped);
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _stage = VoicePlaybackStage.completed;
        _position = Duration.zero;
        _playbackError = null;
      });
    });
    VoicePlayerLifecycleHandler.instance.register(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_primeSource());
    });
  }

  @override
  void didUpdateWidget(covariant MessengerVoicePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _primedSource = null;
      unawaited(_resetPlayerForNewSource());
    }
  }

  Future<void> _resetPlayerForNewSource() async {
    _cancelLoadingFallbackTimer();
    try {
      await _player.stop();
    } catch (_) {}
    if (!mounted) {
      return;
    }
    setState(() {
      _duration = Duration.zero;
      _position = Duration.zero;
      _stage = VoicePlaybackStage.loading;
      _playbackError = null;
      _autoPlayWhenReady = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_primeSource());
    });
  }

  @override
  void dispose() {
    _cancelLoadingFallbackTimer();
    VoicePlayerLifecycleHandler.instance.unregister(this);
    _stateSub?.cancel();
    _durationSub?.cancel();
    _positionSub?.cancel();
    _completeSub?.cancel();
    // Best-effort stop before disposing to release any platform-side resources
    // immediately — disposing alone is not always enough on iOS.
    unawaited(_safeStop());
    _player.dispose();
    super.dispose();
  }

  Future<void> _safeStop() async {
    try {
      await _player.stop();
    } catch (_) {}
  }

  /// Stops playback when the host app is being terminated.
  Future<void> _stopForLifecycle() async {
    await _safeStop();
    if (!mounted) {
      return;
    }
    setState(() {
      _stage = _primedSource == null
          ? VoicePlaybackStage.loading
          : VoicePlaybackStage.ready;
      _position = Duration.zero;
    });
  }

  /// Pauses playback when the host app moves to the background so audio does
  /// not continue while the user is in another app.
  Future<void> _pauseForLifecycle() async {
    if (_stage != VoicePlaybackStage.playing) {
      return;
    }
    try {
      await _player.pause();
    } catch (_) {}
  }

  void _handlePlayerState(PlayerState state) {
    if (!mounted) {
      return;
    }
    setState(() {
      switch (state) {
        case PlayerState.playing:
          _stage = VoicePlaybackStage.playing;
          _playbackError = null;
          break;
        case PlayerState.paused:
          // During the initial preparation phase some platforms emit a
          // transient `paused` event before metadata is in. Ignore those so
          // the bubble stays in `loading`. Once we've left loading, every
          // `paused` event is a real user/system pause.
          if (_stage != VoicePlaybackStage.loading) {
            _stage = VoicePlaybackStage.paused;
          }
          break;
        case PlayerState.completed:
          _stage = VoicePlaybackStage.completed;
          _position = Duration.zero;
          break;
        case PlayerState.stopped:
          // Stopped is emitted both as a transient state during preparation
          // and when another bubble starts playing and pre-empts this one.
          // Only honour it once we've already left the loading phase.
          if (_stage != VoicePlaybackStage.loading) {
            _stage = VoicePlaybackStage.ready;
            _position = Duration.zero;
          }
          break;
        case PlayerState.disposed:
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _stage == VoicePlaybackStage.playing;
    final isLoading = _stage == VoicePlaybackStage.loading;
    final awaitingDuration = !_hasKnownDuration;
    // Allow taps while loading so the user can queue an auto-play request,
    // but keep the button visually subdued so it's clear playback hasn't
    // actually started yet.
    final canTap = !_busy;
    final progress = !_hasKnownDuration
        ? 0.0
        : (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              button: true,
              enabled: canTap,
              label: isLoading
                  ? (_autoPlayWhenReady
                      ? 'Audio loading, will play when ready'
                      : 'Audio loading, tap to play when ready')
                  : isPlaying
                      ? 'Pause audio'
                      : 'Play audio',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: canTap ? _onPlayPauseTap : null,
                child: Opacity(
                  opacity: isLoading ? 0.55 : 1.0,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.iconColor.withValues(alpha: 0.12),
                    ),
                    child: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: widget.iconColor,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 135,
              height: 20,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: List.generate(_waveformHeights.length, (index) {
                  final threshold = (index + 1) / _waveformHeights.length;
                  final isActive =
                      !isLoading && !awaitingDuration && progress >= threshold;
                  return Expanded(
                    child: Align(
                      alignment: Alignment.center,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 2,
                        height: _waveformHeights[index],
                        decoration: BoxDecoration(
                          color: isActive
                              ? widget.waveformActiveColor
                              : widget.waveformInactiveColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(width: 8),
            _buildDurationLabel(),
          ],
        ),
        if (_playbackError != null) ...[
          const SizedBox(height: 4),
          Text(
            _playbackError!,
            style: TextStyle(
              color: widget.iconColor.withValues(alpha: 0.9),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDurationLabel() {
    // Never show a numeric time as a stand-in for unknown duration. Keep a
    // spinner until [onDurationChanged] / [getDuration] reports a value > 0,
    // including after the long-timeout "ready" fallback (same for errors).
    if (!_hasKnownDuration) {
      return SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(
          strokeWidth: 1.6,
          valueColor: AlwaysStoppedAnimation<Color>(
            widget.iconColor.withValues(alpha: 0.85),
          ),
        ),
      );
    }
    return Text(
      _timeLabelForUi(),
      style: TextStyle(
        color: widget.iconColor.withValues(alpha: 0.9),
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Future<void> _onPlayPauseTap() async {
    if (_busy) {
      return;
    }
    // While the bubble is still loading, capture the user's intent so we can
    // auto-start playback the moment metadata arrives instead of silently
    // dropping the tap. Tapping again cancels the queued auto-play.
    if (_stage == VoicePlaybackStage.loading) {
      setState(() => _autoPlayWhenReady = !_autoPlayWhenReady);
      return;
    }
    _busy = true;
    try {
      switch (_stage) {
        case VoicePlaybackStage.playing:
          await _pause();
          break;
        case VoicePlaybackStage.paused:
          await _resumeFromPaused();
          break;
        case VoicePlaybackStage.ready:
        case VoicePlaybackStage.completed:
        case VoicePlaybackStage.error:
          await _startPlayback();
          break;
        case VoicePlaybackStage.loading:
          break;
      }
    } finally {
      if (mounted) {
        setState(() {});
      }
      _busy = false;
    }
  }

  Future<void> _pause() async {
    try {
      await _player.pause();
    } catch (_) {
      _setPlaybackError('Unable to pause audio');
    }
  }

  Future<void> _resumeFromPaused() async {
    try {
      await _stopOtherPlayers();
      await _player.resume();
      _clearPlaybackError();
    } catch (_) {
      _setPlaybackError('Unable to resume audio');
    }
  }

  /// Start playback from the beginning (or from a completed state). Reuses the
  /// already-primed source when possible so the play button responds instantly
  /// instead of re-downloading or re-setting the source on every tap.
  Future<void> _startPlayback() async {
    if (_primedSource == widget.source) {
      try {
        await _stopOtherPlayers();
        if (_stage == VoicePlaybackStage.completed) {
          // With ReleaseMode.stop the source is still primed after completion,
          // so a simple seek-to-start + resume is enough to replay without
          // touching the network or recreating the underlying MediaPlayer.
          await _player.seek(Duration.zero);
          if (mounted) {
            setState(() => _position = Duration.zero);
          }
        }
        await _player.resume();
        VoicePlayerLifecycleHandler.instance.markActive(this);
        _clearPlaybackError();
        return;
      } catch (_) {
        // Avoid nuking primed + full re-download on a flaky resume(); try
        // lighter recovery first (same player, same buffered source).
        try {
          await _stopOtherPlayers();
          await _player.stop();
          await _player.resume();
          VoicePlayerLifecycleHandler.instance.markActive(this);
          _clearPlaybackError();
          return;
        } catch (_) {}
        try {
          final reapplied = await _applySource(widget.source);
          if (reapplied && mounted) {
            await _player.resume();
            VoicePlayerLifecycleHandler.instance.markActive(this);
            _clearPlaybackError();
            return;
          }
        } catch (_) {}
        _primedSource = null;
        if (mounted) {
          setState(() {
            _stage = VoicePlaybackStage.loading;
            _position = Duration.zero;
          });
        }
      }
    } else if (mounted) {
      // Source isn't primed yet — surface buffering state instead of leaving
      // the user staring at a disabled-but-silent button on large files.
      setState(() => _stage = VoicePlaybackStage.loading);
    }

    if (widget.preferDeviceFile) {
      final directLocal = await _tryPlayFromDeviceFile(widget.source);
      if (directLocal) {
        return;
      }
    }

    final remotePlayed = await _tryPlayFromUrl(widget.source);
    if (remotePlayed) {
      return;
    }

    final encodedPlayed = await _tryPlayFromUrl(Uri.encodeFull(widget.source));
    if (encodedPlayed) {
      return;
    }

    final cachedPlayed = await _tryPlayFromCachedFile(widget.source);
    if (cachedPlayed) {
      return;
    }

    if (mounted) {
      _primedSource = null;
      setState(() => _stage = VoicePlaybackStage.error);
    }
    _setPlaybackError('Audio cannot be played on this device');
  }

  String _timeLabelForUi() {
    if (!_hasKnownDuration) {
      return '';
    }
    // Keep the same remaining-time readout across play/pause so the label
    // doesn't snap back to the full duration when the user pauses. Only when
    // playback hasn't started yet (or has just completed/reset to zero) do we
    // show the full duration as the "initial" label.
    if (_position > Duration.zero &&
        (_stage == VoicePlaybackStage.playing ||
            _stage == VoicePlaybackStage.paused)) {
      var remaining = _duration - _position;
      if (remaining < Duration.zero) {
        remaining = Duration.zero;
      }
      return _formatDuration(remaining);
    }
    return _formatDuration(_duration);
  }

  Future<void> _primeSource() async {
    if (!mounted || widget.source.isEmpty) {
      return;
    }
    // Same URL is already prepared — never call setSource again. Re-priming
    // when duration was still unknown caused duplicate prepare/HTTP cycles and
    // made the UI jump back to "loading" after play.
    if (_primedSource == widget.source) {
      return;
    }
    if (_stage == VoicePlaybackStage.playing) {
      return;
    }
    final src = widget.source;
    final token = ++_primeToken;
    if (mounted) {
      setState(() {
        _stage = VoicePlaybackStage.loading;
        _playbackError = null;
      });
    }
    _startLoadingFallbackTimer(token);
    try {
      final primed = await _applySource(src);
      if (!primed) {
        if (mounted && token == _primeToken) {
          _cancelLoadingFallbackTimer();
          setState(() => _stage = VoicePlaybackStage.error);
        }
        return;
      }
      if (!mounted || widget.source != src || token != _primeToken) {
        return;
      }
      _primedSource = src;
      // Try once now — for healthy sources with proper metadata this returns
      // the duration straight away.
      Duration? d;
      try {
        d = await _player.getDuration();
      } catch (_) {
        d = null;
      }
      if (!mounted || widget.source != src || token != _primeToken) {
        return;
      }
      if (d != null && d > Duration.zero) {
        setState(() => _duration = d!);
        _markReady();
        return;
      }
      // Duration not yet available — keep the loader visible and wait for the
      // [onDurationChanged] stream listener (or the fallback timer) to drive
      // the transition. The bubble must NOT report ready while duration is
      // still 00:00.
    } catch (_) {
      if (mounted && token == _primeToken) {
        _cancelLoadingFallbackTimer();
        _primedSource = null;
        setState(() => _stage = VoicePlaybackStage.error);
      }
    }
  }

  /// Centralizes the loading → ready transition so every entry point (initial
  /// prime, late duration-stream event, fallback timer) honours queued
  /// auto-play in exactly the same way.
  void _markReady() {
    if (!mounted) {
      return;
    }
    _cancelLoadingFallbackTimer();
    setState(() {
      _stage = VoicePlaybackStage.ready;
      _playbackError = null;
    });
    if (_autoPlayWhenReady) {
      _autoPlayWhenReady = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_onPlayPauseTap());
        }
      });
    }
  }

  /// After [_maxLoadingWindow] without duration metadata, the source is still
  /// prepared and playable. We enable controls but keep the duration slot on a
  /// spinner until a real duration arrives (no `00:00` placeholder).
  void _startLoadingFallbackTimer(int token) {
    _cancelLoadingFallbackTimer();
    _loadingFallbackTimer = Timer(_maxLoadingWindow, () {
      if (!mounted || token != _primeToken) {
        return;
      }
      if (_stage != VoicePlaybackStage.loading) {
        return;
      }
      if (_primedSource == widget.source) {
        _markReady();
      } else {
        setState(() => _stage = VoicePlaybackStage.error);
      }
    });
  }

  void _cancelLoadingFallbackTimer() {
    _loadingFallbackTimer?.cancel();
    _loadingFallbackTimer = null;
  }

  /// Applies the source to the underlying player without starting playback.
  /// Returns true on success, false when the source cannot be resolved.
  Future<bool> _applySource(String src) async {
    if (widget.preferDeviceFile) {
      final file = File(src);
      if (!await file.exists()) {
        return false;
      }
      await _player.setSourceDeviceFile(file.path);
      return true;
    }
    final uri = Uri.tryParse(src);
    final isNetwork =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    if (isNetwork) {
      final cached = await _resolveMediaFile(src);
      if (cached != null) {
        await _player.setSourceDeviceFile(cached.path);
        return true;
      }
      await _player.setSourceUrl(src);
      return true;
    }
    final file = File(src);
    if (!await file.exists()) {
      return false;
    }
    await _player.setSourceDeviceFile(file.path);
    return true;
  }

  String _formatDuration(Duration duration) {
    final safe = duration < Duration.zero ? Duration.zero : duration;
    final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<bool> _tryPlayFromUrl(String url) async {
    try {
      await _stopOtherPlayers();
      await _player.stop();
      await _player.setSourceUrl(url);
      _primedSource = widget.source;
      await _player.resume();
      VoicePlayerLifecycleHandler.instance.markActive(this);
      _clearPlaybackError();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<File?> _resolveMediaFile(String source) async {
    final trimmed = MessengerMediaCacheScope.maybeOf(context) != null
        ? MessengerMediaCacheScope.resolveMediaUrl(context, source)
        : source.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (!messengerMediaSourceIsNetwork(trimmed)) {
      final file = File(trimmed);
      if (await file.exists()) {
        return file;
      }
      return null;
    }
    final scope = MessengerMediaCacheScope.maybeOf(context);
    if (scope == null) {
      return null;
    }
    final headers =
        await MessengerMediaCacheScope.resolveHeaders(context, trimmed);
    return scope.cache.getFile(trimmed, headers: headers);
  }

  Future<bool> _tryPlayFromCachedFile(String originalUrl) async {
    try {
      final file = await _resolveMediaFile(originalUrl);
      if (file == null) {
        return false;
      }
      await _stopOtherPlayers();
      await _player.stop();
      await _player.setSourceDeviceFile(file.path);
      _primedSource = widget.source;
      await _player.resume();
      VoicePlayerLifecycleHandler.instance.markActive(this);
      _clearPlaybackError();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _tryPlayFromDeviceFile(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) {
        return false;
      }
      await _stopOtherPlayers();
      await _player.stop();
      await _player.setSourceDeviceFile(file.path);
      _primedSource = widget.source;
      await _player.resume();
      VoicePlayerLifecycleHandler.instance.markActive(this);
      _clearPlaybackError();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _stopOtherPlayers() async {
    await VoicePlayerLifecycleHandler.instance.stopOthers(this);
  }

  void _setPlaybackError(String message) {
    if (!mounted) {
      return;
    }
    setState(() => _playbackError = message);
  }

  void _clearPlaybackError() {
    if (!mounted) {
      return;
    }
    setState(() => _playbackError = null);
  }
}

/// Tracks every live [MessengerVoicePlayer] so we can:
///   * stop all playback when the host app is detached/terminated, and
///   * pause playback when the app is sent to the background.
///
/// Also serves as the single source of truth for "which player is currently
/// active" so starting a new clip pauses any other clip without relying on a
/// stale static [AudioPlayer] reference.
class VoicePlayerLifecycleHandler with WidgetsBindingObserver {
  VoicePlayerLifecycleHandler._();

  static final VoicePlayerLifecycleHandler instance =
      VoicePlayerLifecycleHandler._();

  final Set<MessengerVoicePlayerState> _players =
      <MessengerVoicePlayerState>{};
  MessengerVoicePlayerState? _active;
  bool _registered = false;

  void register(MessengerVoicePlayerState state) {
    _players.add(state);
    if (!_registered) {
      WidgetsBinding.instance.addObserver(this);
      _registered = true;
    }
  }

  void unregister(MessengerVoicePlayerState state) {
    _players.remove(state);
    if (identical(_active, state)) {
      _active = null;
    }
    if (_players.isEmpty && _registered) {
      WidgetsBinding.instance.removeObserver(this);
      _registered = false;
    }
  }

  void markActive(MessengerVoicePlayerState state) {
    _active = state;
  }

  Future<void> stopOthers(MessengerVoicePlayerState requester) async {
    final active = _active;
    if (active == null || identical(active, requester)) {
      return;
    }
    try {
      await active._player.stop();
    } catch (_) {}
    if (active.mounted) {
      // Surface the stopped state to the other bubble so its play icon resets.
      active._handlePlayerState(PlayerState.stopped);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        for (final player in _players.toList(growable: false)) {
          unawaited(player._pauseForLifecycle());
        }
        break;
      case AppLifecycleState.detached:
        for (final player in _players.toList(growable: false)) {
          unawaited(player._stopForLifecycle());
        }
        break;
      case AppLifecycleState.resumed:
        break;
    }
  }
}

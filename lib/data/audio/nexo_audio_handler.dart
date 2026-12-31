import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:path/path.dart' as p;

import '../../core/error/failures.dart';
import '../../core/utils/crash_logger.dart';
import '../../domain/entities/app_preferences.dart';
import '../../domain/entities/audio_format.dart';
import '../../domain/entities/crossfade_config.dart';
import '../../domain/entities/item_interaction.dart';
import '../../domain/entities/playback_transition.dart';
import '../../domain/entities/repeat_mode.dart';
import '../../domain/entities/replay_gain_config.dart';
import '../../domain/entities/song.dart';

typedef AudioFileCompatibilityChecker = Future<bool> Function(
  String filePath,
  AudioFormat format,
);

/// Minimal player slot contract consumed by [NexoAudioHandler] for each of
/// the two dual-buffer players (`_playerA` / `_playerB`).
///
/// Extracted solely so [NexoAudioHandler] can be unit-tested with in-memory
/// player doubles without mocking internal `just_audio` platform channels.
abstract interface class NexoAudioPlayerPort {
  ja.ProcessingState get processingState;
  bool get playing;
  Duration get position;
  Duration get bufferedPosition;
  double get speed;
  Duration? get duration;

  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<bool> get playingStream;
  Stream<void> get playbackEventStream;
  Stream<ja.ProcessingState> get processingStateStream;

  Future<Duration?> setFilePath(
    String filePath, {
    Duration? initialPosition,
  });
  Future<Duration?> setClip({
    Duration? start,
    Duration? end,
  });
  Future<void> setVolume(double volume);
  Future<void> setSpeed(double speed);
  Future<void> setPitch(double pitch);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration? position);
  Future<void> stop();
  Future<void> dispose();
}

final class _JustAudioPlayerAdapter implements NexoAudioPlayerPort {
  _JustAudioPlayerAdapter(this._player);

  final ja.AudioPlayer _player;

  @override
  ja.ProcessingState get processingState => _player.processingState;

  @override
  bool get playing => _player.playing;

  @override
  Duration get position => _player.position;

  @override
  Duration get bufferedPosition => _player.bufferedPosition;

  @override
  double get speed => _player.speed;

  @override
  Duration? get duration => _player.duration;

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Duration?> get durationStream => _player.durationStream;

  @override
  Stream<bool> get playingStream => _player.playingStream;

  @override
  Stream<void> get playbackEventStream => _player.playbackEventStream;

  @override
  Stream<ja.ProcessingState> get processingStateStream =>
      _player.processingStateStream;

  @override
  Future<Duration?> setFilePath(
    String filePath, {
    Duration? initialPosition,
  }) {
    return _player.setFilePath(
      filePath,
      initialPosition: initialPosition,
    );
  }

  @override
  Future<Duration?> setClip({
    Duration? start,
    Duration? end,
  }) {
    return _player.setClip(start: start, end: end);
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setPitch(double pitch) => _player.setPitch(pitch);

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration? position) => _player.seek(position);

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}

class NexoAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  NexoAudioHandler()
      : _playerA = _JustAudioPlayerAdapter(ja.AudioPlayer()),
        _playerB = _JustAudioPlayerAdapter(ja.AudioPlayer()),
        _preloadDelayOverride = null;

  @visibleForTesting
  NexoAudioHandler.forTest({
    required NexoAudioPlayerPort playerA,
    required NexoAudioPlayerPort playerB,
    Duration? preloadDelayOverride = Duration.zero,
  })  : _playerA = playerA,
        _playerB = playerB,
        _preloadDelayOverride = preloadDelayOverride;

  static const int _mediaQueueWindowRadius = 50;

  static const String actionLike = 'nexo.action.like';
  static const String actionDislike = 'nexo.action.dislike';
  static const String actionShuffle = 'nexo.action.shuffle';
  static const String actionRepeat = 'nexo.action.repeat';
  static const String actionClose = 'nexo.action.close';

  final NexoAudioPlayerPort _playerA;
  final NexoAudioPlayerPort _playerB;
  final Duration? _preloadDelayOverride;

  bool _isPlayerAActive = true;
  bool _isInitialized = false;
  List<Song> _queue = [];
  int _currentIndex = 0;
  int _mediaQueueWindowStart = 0;
  RepeatMode _repeatMode = RepeatMode.off;
  bool _shuffleEnabled = false;
  InteractionType? _currentSongInteraction;
  int? _currentLoadedSongId;
  double _currentSpeed = 1.0;
  double _currentPitch = 1.0;
  double _masterVolume = 1.0;
  CrossfadeConfig _config = CrossfadeConfig.disabled;
  ReplayGainConfig _replayGainConfig = ReplayGainConfig.defaults;
  PerformanceProfile _performanceProfile = PerformanceProfile.balanced;
  Set<AudioFormat> _unsupportedFormats = const {};
  AudioFileCompatibilityChecker? _compatibilityChecker;

  NotificationAction _leftAction =
      AppPreferences.defaults.notificationLeftAction;
  NotificationAction _rightAction =
      AppPreferences.defaults.notificationRightAction;
  bool _stopOnTaskRemoved = AppPreferences.defaults.stopOnTaskRemoved;

  Timer? _crossfadeTimer;
  Timer? _preloadDelayTimer;
  bool _isTransitioning = false;
  bool _isSkipping = false;
  bool _isPausing = false;
  bool _isCrossfadePaused = false;
  String? _activeCrossfadeIncomingTitle;
  double _lastEmittedProgress = -1.0;
  PlaybackTransitionState _lastTransition = PlaybackTransitionState.idle;

  // Serializes background preloads and cancels stale ones on rapid skips or
  // queue switches without blocking active-track playback startup.
  int _preloadEpoch = 0;
  Future<void>? _activePreload;
  NexoAudioPlayerPort? _preloadingSlot;

  // ADR-001 §10.4: latches the end-of-queue episode.
  bool _isEnded = false;

  double _crossfadeProgress = 0.0;
  double _frozenProgress = 0.0;
  Duration _crossfadeTotalDuration = Duration.zero;
  Song? _songA;
  Song? _songB;
  double _gainA = 1.0;
  double _gainB = 1.0;

  Timer? _sleepTimer;
  final StreamController<Duration?> _sleepTimerController =
      StreamController<Duration?>.broadcast();

  void Function(int newIndex)? onQueueAdvanced;
  VoidCallback? onQueueEnded;
  VoidCallback? onToggleLike;
  VoidCallback? onToggleDislike;
  VoidCallback? onToggleShuffle;
  VoidCallback? onCycleRepeat;
  void Function(RepeatMode mode)? onSetRepeatMode;
  VoidCallback? onCloseRequested;

  @visibleForTesting
  double get crossfadeProgressForTest => _crossfadeProgress;

  @visibleForTesting
  double get frozenProgressForTest => _frozenProgress;

  @visibleForTesting
  Duration get crossfadeTotalDurationForTest => _crossfadeTotalDuration;

  @visibleForTesting
  Duration getActualCrossfadeDurationForTest() => _getActualCrossfadeDuration();

  NexoAudioPlayerPort get _activePlayer =>
      _isPlayerAActive ? _playerA : _playerB;
  NexoAudioPlayerPort get _inactivePlayer =>
      _isPlayerAActive ? _playerB : _playerA;
  NexoAudioPlayerPort get player => _activePlayer;

  final StreamController<Duration> _positionController =
      StreamController<Duration>.broadcast();
  final StreamController<Duration?> _durationController =
      StreamController<Duration?>.broadcast();
  final StreamController<bool> _playingController =
      StreamController<bool>.broadcast();
  final StreamController<void> _completedController =
      StreamController<void>.broadcast();
  final StreamController<PlaybackFailure> _errorController =
      StreamController<PlaybackFailure>.broadcast();
  final StreamController<PlaybackTransitionState> _transitionController =
      StreamController<PlaybackTransitionState>.broadcast();

  StreamSubscription<ja.ProcessingState>? _playerAStateSub;
  StreamSubscription<ja.ProcessingState>? _playerBStateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<void>? _playbackEventSub;
  StreamSubscription<bool>? _playingEventSub;

  Stream<Duration> get positionStream => _positionController.stream;
  Stream<Duration?> get durationStream => _durationController.stream;
  Stream<bool> get playingStream => _playingController.stream;
  Stream<void> get completedStream => _completedController.stream;
  Stream<Duration?> get sleepTimerStream => _sleepTimerController.stream;
  Stream<PlaybackFailure> get errorStream => _errorController.stream;
  Stream<PlaybackTransitionState> get transitionStream =>
      _transitionController.stream;

  void _emitTransition(PlaybackTransitionState next) {
    if (_lastTransition == next) {
      return;
    }
    _lastTransition = next;
    if (!_transitionController.isClosed) {
      _transitionController.add(next);
    }
  }

  bool _shouldSkipInactivePreload() {
    return _preloadDelayOverride == null &&
        Platform.isLinux &&
        _config.mode == CrossfadeMode.disabled &&
        _performanceProfile == PerformanceProfile.eco;
  }

  Duration _effectivePreloadDelay() {
    final override = _preloadDelayOverride;
    if (override != null) {
      return override;
    }
    if (Platform.isLinux) {
      return _config.mode == CrossfadeMode.disabled
          ? const Duration(seconds: 4)
          : const Duration(seconds: 2);
    }
    return Duration.zero;
  }

  void _cancelPendingPreloadTimer() {
    _preloadDelayTimer?.cancel();
    _preloadDelayTimer = null;
  }

  double _computeSongGain(Song song) {
    return _replayGainConfig.computeGainFactor(
      trackGainDb: song.replayGainTrackDb,
      albumGainDb: song.replayGainAlbumDb,
      maxLinearGain: Platform.isAndroid
          ? ReplayGainConfig.maxUnclippedLinearGain
          : ReplayGainConfig.maxBoostedLinearGain,
    );
  }

  double _effectiveVolume(double songGain) {
    final double ceiling = Platform.isAndroid
        ? ReplayGainConfig.maxUnclippedLinearGain
        : (_replayGainConfig.preventClipping
            ? ReplayGainConfig.maxUnclippedLinearGain
            : ReplayGainConfig.maxBoostedLinearGain);
    return (songGain * _masterVolume).clamp(0.0, ceiling);
  }

  Future<void> _applyActivePlayerVolume() async {
    if (_isTransitioning || _isCrossfadePaused) {
      final double t =
          (_isCrossfadePaused ? _frozenProgress : _crossfadeProgress)
              .clamp(0.0, 1.0);
      final double smooth = t * t * (3 - 2 * t);
      final double angle = smooth * (pi / 2);
      final double volActive = _effectiveVolume(
        cos(angle) * (_isPlayerAActive ? _gainA : _gainB),
      );
      final double volIncoming = _effectiveVolume(
        sin(angle) * (_isPlayerAActive ? _gainB : _gainA),
      );
      await _activePlayer.setVolume(volActive);
      await _inactivePlayer.setVolume(volIncoming);
      return;
    }
    if (_activePlayer.processingState != ja.ProcessingState.idle) {
      await _activePlayer.setVolume(
        _effectiveVolume(_isPlayerAActive ? _gainA : _gainB),
      );
    }
  }

  void setUnsupportedFormats(Set<AudioFormat> formats) {
    _unsupportedFormats = Set<AudioFormat>.unmodifiable(formats);
  }

  void setCompatibilityChecker(AudioFileCompatibilityChecker? checker) {
    _compatibilityChecker = checker;
  }

  void setNotificationPreferences(AppPreferences prefs) {
    final changed = _leftAction != prefs.notificationLeftAction ||
        _rightAction != prefs.notificationRightAction ||
        _stopOnTaskRemoved != prefs.stopOnTaskRemoved;

    _leftAction = prefs.notificationLeftAction;
    _rightAction = prefs.notificationRightAction;
    _stopOnTaskRemoved = prefs.stopOnTaskRemoved;

    if (changed && _isInitialized) {
      _broadcastState();
    }
  }

  void setShuffleEnabled(bool enabled) {
    if (_shuffleEnabled == enabled) {
      return;
    }
    _shuffleEnabled = enabled;
    if (_isInitialized) {
      _broadcastState();
    }
  }

  void setCurrentSongInteraction(InteractionType? interaction) {
    if (_currentSongInteraction == interaction) {
      return;
    }
    _currentSongInteraction = interaction;
    if (_isInitialized) {
      _broadcastState();
    }
  }

  void _fire(Future<dynamic> f) {
    f.catchError((Object e) {
      developer.log('AudioHandler async error suppressed: $e',
          name: 'nexo.audio');
    });
  }

  Future<void> _stopPlayerIfNeeded(NexoAudioPlayerPort p) async {
    if (p.processingState != ja.ProcessingState.idle || p.playing) {
      await p.stop();
    }
  }

  PlaybackFailure _classifyPlaybackError(
    Object error, {
    Song? song,
    PlaybackFailureReason defaultReason = PlaybackFailureReason.engineError,
  }) {
    if (error is PlaybackFailure) {
      return error;
    }
    final subject = song != null ? '"${song.filePath}"' : 'active track';
    if (error is ja.PlayerInterruptedException) {
      return PlaybackFailure(
        'Playback of $subject was interrupted.',
        reason: PlaybackFailureReason.engineError,
        cause: error,
      );
    }
    if (error is ja.PlayerException) {
      return PlaybackFailure(
        'Could not decode $subject: ${error.message}',
        reason: PlaybackFailureReason.decodeError,
        cause: error,
      );
    }
    if (error is FileSystemException || error is FormatException) {
      return PlaybackFailure(
        'Could not decode $subject: $error',
        reason: PlaybackFailureReason.decodeError,
        cause: error,
      );
    }
    return PlaybackFailure(
      'Unexpected error playing $subject.',
      reason: defaultReason,
      cause: error,
    );
  }

  void _emitError(PlaybackFailure failure) {
    if (!_errorController.isClosed) {
      _errorController.add(failure);
    }
  }

  AudioServiceRepeatMode _toAudioServiceRepeatMode(RepeatMode mode) {
    switch (mode) {
      case RepeatMode.off:
        return AudioServiceRepeatMode.none;
      case RepeatMode.all:
        return AudioServiceRepeatMode.all;
      case RepeatMode.one:
        return AudioServiceRepeatMode.one;
    }
  }

  MediaControl? _buildSlotControl(NotificationAction action) {
    final isLiked = _currentSongInteraction == InteractionType.like;
    final isDisliked = _currentSongInteraction == InteractionType.dislike;

    return switch (action) {
      NotificationAction.none => null,
      NotificationAction.like => MediaControl(
          androidIcon: isLiked
              ? 'drawable/ic_notif_like_filled'
              : 'drawable/ic_notif_like',
          label: isLiked ? 'Unlike' : 'Like',
          action: MediaAction.custom,
          customAction: const CustomMediaAction(name: actionLike),
        ),
      NotificationAction.dislike => MediaControl(
          androidIcon: isDisliked
              ? 'drawable/ic_notif_dislike_filled'
              : 'drawable/ic_notif_dislike',
          label: isDisliked ? 'Remove Dislike' : 'Dislike',
          action: MediaAction.custom,
          customAction: const CustomMediaAction(name: actionDislike),
        ),
      NotificationAction.shuffle => MediaControl(
          androidIcon: _shuffleEnabled
              ? 'drawable/ic_notif_shuffle_on'
              : 'drawable/ic_notif_shuffle',
          label: _shuffleEnabled ? 'Shuffle On' : 'Shuffle',
          action: MediaAction.custom,
          customAction: const CustomMediaAction(name: actionShuffle),
        ),
      NotificationAction.repeat => switch (_repeatMode) {
          RepeatMode.off => const MediaControl(
              androidIcon: 'drawable/ic_notif_repeat',
              label: 'Repeat Off',
              action: MediaAction.custom,
              customAction: CustomMediaAction(name: actionRepeat),
            ),
          RepeatMode.all => const MediaControl(
              androidIcon: 'drawable/ic_notif_repeat_all',
              label: 'Repeat All',
              action: MediaAction.custom,
              customAction: CustomMediaAction(name: actionRepeat),
            ),
          RepeatMode.one => const MediaControl(
              androidIcon: 'drawable/ic_notif_repeat_one',
              label: 'Repeat One',
              action: MediaAction.custom,
              customAction: CustomMediaAction(name: actionRepeat),
            ),
        },
      NotificationAction.close => const MediaControl(
          androidIcon: 'drawable/ic_notif_close',
          label: 'Close',
          action: MediaAction.custom,
          customAction: CustomMediaAction(name: actionClose),
        ),
    };
  }

  List<MediaControl> _buildNotificationControls({required bool playing}) {
    final leftControl = _buildSlotControl(_leftAction);
    final rightControl = _buildSlotControl(_rightAction);

    return [
      if (leftControl != null) leftControl,
      MediaControl.skipToPrevious,
      if (playing) MediaControl.pause else MediaControl.play,
      MediaControl.skipToNext,
      if (rightControl != null) rightControl,
    ];
  }

  List<int> _buildCompactActionIndices(List<MediaControl> controls) {
    final transportStart = _leftAction != NotificationAction.none ? 1 : 0;
    if (transportStart + 2 >= controls.length) {
      return const [0, 1, 2];
    }
    return [transportStart, transportStart + 1, transportStart + 2];
  }

  void _emitPlaybackState({
    required AudioProcessingState processingState,
    required bool playing,
    required Duration updatePosition,
    required Duration bufferedPosition,
    required double speed,
    required int? queueIndex,
  }) {
    final controls = _buildNotificationControls(playing: playing);
    playbackState.add(playbackState.value.copyWith(
      controls: controls,
      systemActions: const {
        MediaAction.seek,
        MediaAction.setRepeatMode,
        MediaAction.setShuffleMode,
      },
      androidCompactActionIndices: _buildCompactActionIndices(controls),
      repeatMode: _toAudioServiceRepeatMode(_repeatMode),
      shuffleMode: _shuffleEnabled
          ? AudioServiceShuffleMode.all
          : AudioServiceShuffleMode.none,
      processingState: processingState,
      playing: playing,
      updatePosition: updatePosition,
      bufferedPosition: bufferedPosition,
      speed: speed,
      queueIndex: queueIndex,
    ));
  }

  void init() {
    _isInitialized = true;
    _emitPlaybackState(
      processingState: AudioProcessingState.idle,
      playing: false,
      updatePosition: Duration.zero,
      bufferedPosition: Duration.zero,
      speed: _currentSpeed,
      queueIndex: null,
    );

    // ADR-001 §10.2: only the ACTIVE player may declare a natural end.
    _playerAStateSub = _playerA.processingStateStream.listen((state) {
      if (state == ja.ProcessingState.completed &&
          !_isTransitioning &&
          identical(_playerA, _activePlayer)) {
        _onNaturalEnd();
      }
    });
    _playerBStateSub = _playerB.processingStateStream.listen((state) {
      if (state == ja.ProcessingState.completed &&
          !_isTransitioning &&
          identical(_playerB, _activePlayer)) {
        _onNaturalEnd();
      }
    });

    _switchActivePlayer();
  }

  void _broadcastState([Object? _]) {
    final playing = _activePlayer.playing;
    var processingState = const {
          ja.ProcessingState.idle: AudioProcessingState.idle,
          ja.ProcessingState.loading: AudioProcessingState.loading,
          ja.ProcessingState.buffering: AudioProcessingState.buffering,
          ja.ProcessingState.ready: AudioProcessingState.ready,
          ja.ProcessingState.completed: AudioProcessingState.completed,
        }[_activePlayer.processingState] ??
        AudioProcessingState.idle;

    if (playing && processingState != AudioProcessingState.ready) {
      processingState = AudioProcessingState.ready;
    }

    final windowLength = queue.value.length;
    final int? windowQueueIndex = (_isEnded || windowLength == 0)
        ? null
        : (_currentIndex - _mediaQueueWindowStart).clamp(0, windowLength - 1);

    _emitPlaybackState(
      processingState: processingState,
      playing: playing,
      updatePosition: _activePlayer.position,
      bufferedPosition: _activePlayer.bufferedPosition,
      speed: _activePlayer.speed,
      queueIndex: windowQueueIndex,
    );
  }

  void _onPlayerStreamError(Object error, StackTrace stackTrace) {
    if (_isEnded) {
      return;
    }
    developer.log(
      'Active player stream error: $error',
      name: 'nexo.audio',
      error: error,
      stackTrace: stackTrace,
    );
    final currentSong = (_currentIndex >= 0 && _currentIndex < _queue.length)
        ? _queue[_currentIndex]
        : null;
    _emitError(_classifyPlaybackError(error, song: currentSong));
  }

  void _switchActivePlayer() {
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playingSub?.cancel();
    _playbackEventSub?.cancel();
    _playingEventSub?.cancel();

    _positionSub = _activePlayer.positionStream.listen((pos) {
      if (!_positionController.isClosed) {
        _positionController.add(pos);
      }
      _checkCrossfadeTrigger(pos);
    });
    _durationSub = _activePlayer.durationStream.listen((dur) {
      if (!_durationController.isClosed) {
        _durationController.add(dur);
      }
    });
    _playingSub = _activePlayer.playingStream.listen((isPlaying) {
      if (!_playingController.isClosed) {
        _playingController.add(isPlaying);
      }
    });
    _playbackEventSub = _activePlayer.playbackEventStream.listen(
      _broadcastState,
      onError: _onPlayerStreamError,
    );
    _playingEventSub = _activePlayer.playingStream.listen(_broadcastState);

    _fire(_activePlayer.setSpeed(_currentSpeed));
    _fire(_activePlayer.setPitch(_currentPitch));
  }

  int? _getNextIndex() {
    if (_queue.isEmpty) {
      return null;
    }
    if (_repeatMode == RepeatMode.one) {
      return _currentIndex;
    }
    if (_currentIndex + 1 < _queue.length) {
      return _currentIndex + 1;
    }
    if (_repeatMode == RepeatMode.all) {
      return 0;
    }
    return null;
  }

  int? _getPreviousIndex() {
    if (_queue.isEmpty) {
      return null;
    }
    if (_repeatMode == RepeatMode.one) {
      return _currentIndex;
    }
    if (_currentIndex > 0) {
      return _currentIndex - 1;
    }
    if (_repeatMode == RepeatMode.all) {
      return _queue.length - 1;
    }
    return 0;
  }

  Future<void> _loadSongIntoPlayer(NexoAudioPlayerPort targetPlayer, Song song,
      {Duration startAt = Duration.zero}) async {
    try {
      if (targetPlayer.processingState != ja.ProcessingState.idle ||
          targetPlayer.playing) {
        await targetPlayer.stop();
      }

      if (_unsupportedFormats.contains(song.format)) {
        throw PlaybackFailure(
          'Codec for "${song.format.name}" is not supported by this device.',
          reason: PlaybackFailureReason.decodeError,
        );
      }

      final checker = _compatibilityChecker;
      if (checker != null &&
          (song.format == AudioFormat.aac || song.format == AudioFormat.webm)) {
        final isSupported = await checker(song.filePath, song.format);
        if (!isSupported) {
          throw PlaybackFailure(
            'Audio track codec inside "${p.basename(song.filePath)}" is not supported by this device.',
            reason: PlaybackFailureReason.decodeError,
          );
        }
      }

      final startTrim =
          Duration(milliseconds: song.silenceTrim.leadingSilenceMs);
      final endTrim =
          Duration(milliseconds: song.silenceTrim.trailingSilenceMs);
      final effectiveEnd = song.duration - endTrim;

      await targetPlayer.setFilePath(song.filePath,
          initialPosition: startAt + startTrim);
      if ((startTrim > Duration.zero || endTrim > Duration.zero) &&
          effectiveEnd > startTrim) {
        await targetPlayer.setClip(start: startTrim, end: effectiveEnd);
      }

      final double gainFactor = _computeSongGain(song);
      await targetPlayer.setVolume(_effectiveVolume(gainFactor));

      if (identical(targetPlayer, _playerA)) {
        _songA = song;
        _gainA = gainFactor;
      } else {
        _songB = song;
        _gainB = gainFactor;
      }

      if (identical(targetPlayer, _activePlayer)) {
        _currentLoadedSongId = song.id.value;
      }
    } catch (e) {
      developer.log('Error loading song ${song.title}: $e', name: 'nexo.audio');
      rethrow;
    }
  }

  void _schedulePreloadInactiveSlot(int? targetIndex) {
    _cancelPendingPreloadTimer();

    if (_shouldSkipInactivePreload()) {
      _preloadEpoch++;
      _fire(_stopPlayerIfNeeded(_inactivePlayer));
      return;
    }

    final epoch = ++_preloadEpoch;
    final slot = _inactivePlayer;

    void enqueueNow() {
      if (epoch != _preloadEpoch ||
          _isEnded ||
          _isTransitioning ||
          _isCrossfadePaused ||
          !identical(slot, _inactivePlayer)) {
        return;
      }

      if (_activePreload == null) {
        late final Future<void> run;
        run = _preloadInactiveSlot(targetIndex, epoch, slot).whenComplete(() {
          if (identical(_activePreload, run)) {
            _activePreload = null;
          }
        });
        _activePreload = run;
        _fire(run);
        return;
      }

      late final Future<void> chained;
      chained = _activePreload!
          .catchError((Object _) {})
          .then((_) => _preloadInactiveSlot(targetIndex, epoch, slot))
          .whenComplete(() {
        if (identical(_activePreload, chained)) {
          _activePreload = null;
        }
      });
      _activePreload = chained;
      _fire(chained);
    }

    final delay = _effectivePreloadDelay();
    if (delay > Duration.zero &&
        targetIndex != null &&
        targetIndex >= 0 &&
        targetIndex < _queue.length) {
      _preloadDelayTimer = Timer(delay, () {
        _preloadDelayTimer = null;
        enqueueNow();
      });
      return;
    }

    enqueueNow();
  }

  /// ADR-002 Decision 1: preloading onto [_inactivePlayer] is best-effort.
  /// Failures are logged and leave [_inactivePlayer] stopped/idle without
  /// aborting the active track or emitting onto [errorStream].
  Future<void> _preloadInactiveSlot(
    int? targetIndex,
    int epoch,
    NexoAudioPlayerPort slot,
  ) async {
    if (epoch != _preloadEpoch ||
        _isEnded ||
        _isTransitioning ||
        _isCrossfadePaused ||
        !identical(slot, _inactivePlayer)) {
      return;
    }

    if (targetIndex == null ||
        targetIndex < 0 ||
        targetIndex >= _queue.length) {
      await _stopPlayerIfNeeded(slot);
      return;
    }

    final targetSong = _queue[targetIndex];
    final watch = Stopwatch()..start();
    _preloadingSlot = slot;
    try {
      await _loadSongIntoPlayer(slot, targetSong);
      if (epoch != _preloadEpoch ||
          _isEnded ||
          _isTransitioning ||
          _isCrossfadePaused ||
          !identical(slot, _inactivePlayer)) {
        if (!_isTransitioning && !_isCrossfadePaused) {
          await _stopPlayerIfNeeded(slot);
        }
        return;
      }
      await slot.pause();
      if (epoch != _preloadEpoch ||
          _isEnded ||
          _isTransitioning ||
          _isCrossfadePaused ||
          !identical(slot, _inactivePlayer)) {
        return;
      }
      await slot.setVolume(0.0);
      watch.stop();
      CrashLogger.logEvent(
        'audio.latency',
        'phase=preload_inactive id=${targetSong.id.value} '
            'ms=${watch.elapsedMilliseconds}',
      );
    } catch (e, st) {
      watch.stop();
      developer.log(
        'Best-effort preload failed for "${targetSong.title}": $e',
        name: 'nexo.audio',
        error: e,
        stackTrace: st,
      );
      CrashLogger.logEvent(
        'audio.preload',
        'Preload failed for song id=${targetSong.id.value} '
            'format=${targetSong.format.name} (${e.runtimeType})',
      );
      try {
        await slot.setVolume(0.0);
        await _stopPlayerIfNeeded(slot);
      } catch (_) {}
    } finally {
      if (identical(_preloadingSlot, slot)) {
        _preloadingSlot = null;
      }
    }
  }

  Uri? _getArtUri(String? coverArtPath) {
    if (coverArtPath != null && coverArtPath.isNotEmpty) {
      return Uri.file(coverArtPath);
    }
    return null;
  }

  MediaItem _toMediaItem(Song song) {
    return MediaItem(
      id: song.id.value.toString(),
      title: song.title,
      artist: song.trackArtistId.value,
      album: song.albumId?.value ?? 'Nexo Audio',
      duration: song.duration,
      artUri: _getArtUri(song.coverArtPath),
    );
  }

  Future<void> _updateMediaSessionWindow() async {
    if (_queue.isEmpty || _currentIndex < 0 || _currentIndex >= _queue.length) {
      _mediaQueueWindowStart = 0;
      await updateQueue(const []);
      return;
    }

    final start = max(0, _currentIndex - _mediaQueueWindowRadius);
    final end = min(_queue.length, _currentIndex + _mediaQueueWindowRadius + 1);
    _mediaQueueWindowStart = start;

    final windowItems = <MediaItem>[
      for (var i = start; i < end; i++) _toMediaItem(_queue[i]),
    ];
    await updateQueue(windowItems);
  }

  Future<void> _refreshMediaSessionWindowIfNeeded() async {
    if (_queue.isEmpty || _currentIndex < 0 || _currentIndex >= _queue.length) {
      return;
    }
    final currentWindowLength = queue.value.length;
    if (currentWindowLength == 0 ||
        _currentIndex < _mediaQueueWindowStart ||
        _currentIndex >= _mediaQueueWindowStart + currentWindowLength) {
      await _updateMediaSessionWindow();
    }
  }

  Future<void> syncQueue(
      List<Song> songs, int currentIndex, RepeatMode repeatMode) async {
    final totalWatch = Stopwatch()..start();
    _cancelPendingPreloadTimer();
    _preloadEpoch++;
    _queue = songs;
    _repeatMode = repeatMode;

    if (_queue.isEmpty || currentIndex < 0 || currentIndex >= _queue.length) {
      // ADR-001 §10.4: empty, negative, or out-of-range indices latch ended.
      _isEnded = true;
      await _abortCrossfade();
      await _stopPlayerIfNeeded(_activePlayer);
      await _stopPlayerIfNeeded(_inactivePlayer);
      _currentLoadedSongId = null;
      _currentIndex = _queue.isEmpty ? 0 : _queue.length - 1;
      await _updateMediaSessionWindow();
      mediaItem.add(null);
      _emitPlaybackState(
        processingState: AudioProcessingState.idle,
        playing: false,
        updatePosition: Duration.zero,
        bufferedPosition: Duration.zero,
        speed: _currentSpeed,
        queueIndex: null,
      );
      return;
    }

    _isEnded = false;

    final newCurrentSong = _queue[currentIndex];
    final isSameSong = _currentLoadedSongId == newCurrentSong.id.value;
    _currentIndex = currentIndex;

    await _updateMediaSessionWindow();
    mediaItem.add(_toMediaItem(newCurrentSong));

    if (!isSameSong) {
      playbackState.add(playbackState.value.copyWith(
        processingState: AudioProcessingState.loading,
      ));
      await _abortCrossfade();
      if (identical(_preloadingSlot, _playerA) && _activePreload != null) {
        await _activePreload;
      }
      final loadWatch = Stopwatch()..start();
      try {
        await _loadSongIntoPlayer(_playerA, newCurrentSong);
      } catch (_) {
        await _stopPlayerIfNeeded(_playerA);
        await _stopPlayerIfNeeded(_inactivePlayer);
        _currentLoadedSongId = null;
        _emitPlaybackState(
          processingState: AudioProcessingState.idle,
          playing: false,
          updatePosition: Duration.zero,
          bufferedPosition: Duration.zero,
          speed: _currentSpeed,
          queueIndex: queue.value.isEmpty
              ? null
              : (_currentIndex - _mediaQueueWindowStart)
                  .clamp(0, queue.value.length - 1),
        );
        rethrow;
      } finally {
        loadWatch.stop();
        CrashLogger.logEvent(
          'audio.latency',
          'phase=load_active id=${newCurrentSong.id.value} '
              'ms=${loadWatch.elapsedMilliseconds}',
        );
      }
      _isPlayerAActive = true;
      _switchActivePlayer();
    } else if (_isTransitioning ||
        _isCrossfadePaused ||
        _frozenProgress > 0.0) {
      await _abortCrossfade();
    }

    // Do not block playback startup waiting for the second mpv demuxer to open
    // and probe the next track.
    final nextIndex = _getNextIndex();
    _schedulePreloadInactiveSlot(nextIndex);
    _broadcastState();

    totalWatch.stop();
    CrashLogger.logEvent(
      'audio.latency',
      'phase=sync_queue same_song=$isSameSong '
          'ms=${totalWatch.elapsedMilliseconds}',
    );
  }

  Future<void> loadDirectly(Song song,
      {Duration startAt = Duration.zero}) async {
    _cancelPendingPreloadTimer();
    _preloadEpoch++;
    _isEnded = false;
    await _abortCrossfade();
    _queue = [song];
    _currentIndex = 0;
    _mediaQueueWindowStart = 0;

    final item = _toMediaItem(song);
    await updateQueue([item]);
    mediaItem.add(item);

    playbackState.add(playbackState.value.copyWith(
      processingState: AudioProcessingState.loading,
    ));

    if (identical(_preloadingSlot, _playerA) && _activePreload != null) {
      await _activePreload;
    }

    try {
      await _loadSongIntoPlayer(_playerA, song, startAt: startAt);
    } catch (_) {
      await _stopPlayerIfNeeded(_playerA);
      await _stopPlayerIfNeeded(_playerB);
      _currentLoadedSongId = null;
      _emitPlaybackState(
        processingState: AudioProcessingState.idle,
        playing: false,
        updatePosition: Duration.zero,
        bufferedPosition: Duration.zero,
        speed: _currentSpeed,
        queueIndex: 0,
      );
      rethrow;
    }
    _isPlayerAActive = true;
    _switchActivePlayer();
    await _stopPlayerIfNeeded(_playerB);
    _broadcastState();
  }

  void _onNaturalEnd() {
    if (_isTransitioning || _isEnded) {
      return;
    }
    if (!_completedController.isClosed) {
      _completedController.add(null);
    }
    _fire(_instantSkip());
  }

  bool _isConsecutiveSameAlbumTrack(Song outSong, Song inSong) {
    final outAlbum = outSong.albumId;
    final inAlbum = inSong.albumId;
    if (outAlbum == null || inAlbum == null || outAlbum != inAlbum) {
      return false;
    }
    final outDisc = outSong.discNumber ?? 1;
    final inDisc = inSong.discNumber ?? 1;
    if (outDisc != inDisc) {
      return false;
    }
    final outTrack = outSong.trackNumber;
    final inTrack = inSong.trackNumber;
    if (outTrack == null || inTrack == null) {
      return false;
    }
    return inTrack == outTrack + 1;
  }

  Duration _getActualCrossfadeDuration() {
    if (_config.mode == CrossfadeMode.disabled) {
      return Duration.zero;
    }
    final nextIndex = _getNextIndex();
    if (nextIndex == null) {
      return Duration.zero;
    }

    final outSong = _queue[_currentIndex];
    final inSong = _queue[nextIndex];
    final maxAllowed = Duration(
        milliseconds: (min(outSong.duration.inMilliseconds,
                    inSong.duration.inMilliseconds) *
                0.3)
            .toInt());

    Duration calculated;
    if (_config.isAutoDuration ||
        _config.mode == CrossfadeMode.intelligent ||
        _config.mode == CrossfadeMode.autoMix) {
      final totalSilence = outSong.silenceTrim.trailingSilenceMs +
          inSong.silenceTrim.leadingSilenceMs;
      if (totalSilence <= 0) {
        // Real PCM silence analysis belongs to Phase 4. When silence metadata
        // is unpopulated, avoid forcing an aggressive 8s fade: keep
        // consecutive album tracks gapless and fall back conservatively.
        if (_isConsecutiveSameAlbumTrack(outSong, inSong)) {
          return Duration.zero;
        }
        final fallbackMs = _config.duration > Duration.zero
            ? _config.duration.inMilliseconds
            : 4000;
        calculated = Duration(milliseconds: fallbackMs.clamp(2000, 8000));
      } else if (totalSilence > 4000) {
        calculated = const Duration(seconds: 2);
      } else if (totalSilence < 500) {
        calculated = const Duration(seconds: 8);
      } else {
        final ratio = 1 - ((totalSilence - 500) / 3500);
        calculated = Duration(milliseconds: (2000 + (6000 * ratio)).round());
      }
    } else {
      calculated = _config.duration;
    }

    if (_performanceProfile == PerformanceProfile.eco &&
        calculated > const Duration(seconds: 4)) {
      calculated = const Duration(seconds: 4);
    }

    return calculated > maxAllowed ? maxAllowed : calculated;
  }

  void _checkCrossfadeTrigger(Duration pos) {
    if (_isTransitioning ||
        _isPausing ||
        _isCrossfadePaused ||
        _frozenProgress > 0.0 ||
        _isEnded ||
        !_activePlayer.playing ||
        _config.mode == CrossfadeMode.disabled) {
      return;
    }
    final nextIndex = _getNextIndex();
    if (nextIndex == null) {
      return;
    }
    final duration = _activePlayer.duration;
    if (duration == null) {
      return;
    }
    final crossfadeDur = _getActualCrossfadeDuration();
    if (crossfadeDur == Duration.zero) {
      return;
    }
    final remaining = duration - pos;
    if (remaining <= crossfadeDur) {
      if (remaining.inMilliseconds <= 0) {
        return;
      }
      _startCrossfade(remaining);
    }
  }

  void _startCrossfade(Duration duration, {bool resuming = false}) {
    if (_isTransitioning ||
        _inactivePlayer.processingState == ja.ProcessingState.idle) {
      return;
    }
    if (duration.inMilliseconds <= 0) {
      if (resuming) {
        _completeCrossfade();
      }
      return;
    }

    _isTransitioning = true;
    _isCrossfadePaused = false;

    final startProgress = resuming ? _frozenProgress.clamp(0.0, 1.0) : 0.0;
    if (!resuming) {
      _crossfadeProgress = 0.0;
      _crossfadeTotalDuration = duration;
    }
    _frozenProgress = 0.0;
    _lastEmittedProgress = startProgress;

    if (resuming && startProgress >= 1.0) {
      _completeCrossfade();
      return;
    }

    final nextIndex = _getNextIndex();
    final incomingTitle =
        (nextIndex != null && nextIndex >= 0 && nextIndex < _queue.length)
            ? _queue[nextIndex].title
            : _activeCrossfadeIncomingTitle;
    _activeCrossfadeIncomingTitle = incomingTitle;
    _emitTransition(
      PlaybackTransitionState(
        isCrossfading: true,
        incomingTitle: incomingTitle,
        isPaused: false,
        progress: startProgress,
        remainingDuration: duration,
      ),
    );

    final remainingSpan = 1.0 - startProgress;
    var lastTickTime = DateTime.now();
    var accumulatedTrackMs = 0.0;

    _fire(_activePlayer.setSpeed(_currentSpeed));
    _fire(_inactivePlayer.setSpeed(_currentSpeed));
    if (!_activePlayer.playing) {
      _fire(_activePlayer.play());
    }
    if (!_inactivePlayer.playing) {
      _fire(_inactivePlayer.play());
    }

    final tickRate = _performanceProfile == PerformanceProfile.eco
        ? const Duration(milliseconds: 50)
        : const Duration(milliseconds: 30);

    _crossfadeTimer = Timer.periodic(tickRate, (timer) {
      final now = DateTime.now();
      final wallDeltaMs =
          max(0, now.difference(lastTickTime).inMicroseconds) / 1000.0;
      lastTickTime = now;

      final effectiveSpeed = _currentSpeed > 0.0 ? _currentSpeed : 1.0;
      accumulatedTrackMs += wallDeltaMs * effectiveSpeed;

      final rawProgress = startProgress +
          (accumulatedTrackMs / duration.inMilliseconds) * remainingSpan;

      if (rawProgress >= 1.0) {
        _crossfadeProgress = 1.0;
        timer.cancel();
        _completeCrossfade();
        return;
      }

      _crossfadeProgress = rawProgress;
      final double t = _crossfadeProgress;
      final double smooth = t * t * (3 - 2 * t);
      final double angle = smooth * (pi / 2);

      final double volActive = _effectiveVolume(
        cos(angle) * (_isPlayerAActive ? _gainA : _gainB),
      );
      final double volIncoming = _effectiveVolume(
        sin(angle) * (_isPlayerAActive ? _gainB : _gainA),
      );

      _fire(_activePlayer.setVolume(volActive));
      _fire(_inactivePlayer.setVolume(volIncoming));

      if ((rawProgress - _lastEmittedProgress).abs() >= 0.02) {
        _lastEmittedProgress = rawProgress;
        final remainingMs =
            max(0, (duration.inMilliseconds - accumulatedTrackMs).round());
        _emitTransition(
          PlaybackTransitionState(
            isCrossfading: true,
            incomingTitle: incomingTitle,
            isPaused: false,
            progress: rawProgress,
            remainingDuration: Duration(milliseconds: remainingMs),
          ),
        );
      }
    });
  }

  @visibleForTesting
  void completeCrossfadeForTest() => _completeCrossfade();

  void _completeCrossfade() {
    _isTransitioning = false;
    _isCrossfadePaused = false;
    _frozenProgress = 0.0;
    _crossfadeProgress = 0.0;
    _crossfadeTotalDuration = Duration.zero;
    _lastEmittedProgress = -1.0;
    _activeCrossfadeIncomingTitle = null;
    if (_crossfadeTimer != null) {
      _crossfadeTimer!.cancel();
      _crossfadeTimer = null;
    }
    _emitTransition(PlaybackTransitionState.idle);

    if (!_completedController.isClosed) {
      _completedController.add(null);
    }

    final nextIndex = _getNextIndex();
    if (nextIndex == null) {
      _fire(_stopPlayerIfNeeded(_inactivePlayer));
      if (!_isEnded) {
        _isEnded = true;
        onQueueEnded?.call();
      }
      return;
    }

    final outgoingPlayer = _activePlayer;
    _currentIndex = nextIndex;
    _isPlayerAActive = !_isPlayerAActive;
    _switchActivePlayer();

    _fire(_activePlayer
        .setVolume(_effectiveVolume(_isPlayerAActive ? _gainA : _gainB)));
    _fire(_stopPlayerIfNeeded(outgoingPlayer));

    final currentSong = _queue[_currentIndex];
    _currentLoadedSongId = currentSong.id.value;
    mediaItem.add(_toMediaItem(currentSong));
    onQueueAdvanced?.call(_currentIndex);

    _fire(_refreshMediaSessionWindowIfNeeded());
    _schedulePreloadInactiveSlot(_getNextIndex());
  }

  /// ADR-002 Decision 4: when an active or frozen crossfade is aborted,
  /// stop [_inactivePlayer] cleanly so it never continues playing silently at
  /// volume 0.0 in the background. When not transitioning, leave any ready
  /// preloaded [_inactivePlayer] untouched for gapless playback.
  Future<void> _abortCrossfade() async {
    final wasCrossfading =
        _isTransitioning || _isCrossfadePaused || _frozenProgress > 0.0;
    if (_crossfadeTimer != null) {
      _crossfadeTimer!.cancel();
      _crossfadeTimer = null;
    }
    _isTransitioning = false;
    _isCrossfadePaused = false;
    _frozenProgress = 0.0;
    _crossfadeProgress = 0.0;
    _crossfadeTotalDuration = Duration.zero;
    _lastEmittedProgress = -1.0;
    _activeCrossfadeIncomingTitle = null;
    _emitTransition(PlaybackTransitionState.idle);
    _fire(
        _playerA.setVolume(_isPlayerAActive ? _effectiveVolume(_gainA) : 0.0));
    _fire(
        _playerB.setVolume(_isPlayerAActive ? 0.0 : _effectiveVolume(_gainB)));
    if (wasCrossfading) {
      await _stopPlayerIfNeeded(_inactivePlayer);
    }
  }

  Future<void> _instantSkip() async {
    final nextIndex = _getNextIndex();
    if (nextIndex == null) {
      if (!_isEnded) {
        _isEnded = true;
        onQueueEnded?.call();
      }
      return;
    }

    final targetSong = _queue[nextIndex];
    final outgoingPlayer = _activePlayer;
    final incomingPlayer = _inactivePlayer;

    if (incomingPlayer.processingState == ja.ProcessingState.idle) {
      try {
        await _loadSongIntoPlayer(incomingPlayer, targetSong);
      } catch (e, st) {
        developer.log(
          'On-demand load failed for "${targetSong.title}": $e',
          name: 'nexo.audio',
          error: e,
          stackTrace: st,
        );
        await _stopPlayerIfNeeded(outgoingPlayer);
        await _stopPlayerIfNeeded(incomingPlayer);
        _currentIndex = nextIndex;
        _currentLoadedSongId = null;
        mediaItem.add(_toMediaItem(targetSong));
        onQueueAdvanced?.call(_currentIndex);
        _fire(_refreshMediaSessionWindowIfNeeded());
        _emitError(_classifyPlaybackError(
          e,
          song: targetSong,
          defaultReason: PlaybackFailureReason.decodeError,
        ));
        return;
      }
    }

    _currentIndex = nextIndex;
    _isPlayerAActive = !_isPlayerAActive;
    _switchActivePlayer();

    _currentLoadedSongId = targetSong.id.value;
    _fire(_activePlayer
        .setVolume(_effectiveVolume(_isPlayerAActive ? _gainA : _gainB)));
    _fire(_activePlayer.play());

    await _stopPlayerIfNeeded(outgoingPlayer);

    mediaItem.add(_toMediaItem(targetSong));
    onQueueAdvanced?.call(_currentIndex);

    _fire(_refreshMediaSessionWindowIfNeeded());
    _schedulePreloadInactiveSlot(_getNextIndex());
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    if (duration == null || duration.inMinutes <= 0) {
      if (!_sleepTimerController.isClosed) {
        _sleepTimerController.add(null);
      }
      return;
    }
    final endTime = DateTime.now().add(duration);
    if (!_sleepTimerController.isClosed) {
      _sleepTimerController.add(duration);
    }
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = endTime.difference(DateTime.now());
      if (remaining.isNegative) {
        timer.cancel();
        if (!_sleepTimerController.isClosed) {
          _sleepTimerController.add(null);
        }
        _fire(pause());
      } else if (!_sleepTimerController.isClosed) {
        _sleepTimerController.add(remaining);
      }
    });
  }

  @override
  Future<void> play() async {
    if (_isEnded) {
      return;
    }
    if (_isCrossfadePaused || _frozenProgress > 0.0) {
      _isCrossfadePaused = false;
      final totalDuration = _crossfadeTotalDuration > Duration.zero
          ? _crossfadeTotalDuration
          : _getActualCrossfadeDuration();
      final remainingFraction = (1.0 - _frozenProgress).clamp(0.0, 1.0);
      final remainingDuration = Duration(
        milliseconds:
            (totalDuration.inMilliseconds * remainingFraction).round(),
      );
      if (remainingDuration.inMilliseconds <= 0) {
        _completeCrossfade();
        return;
      }
      _startCrossfade(remainingDuration, resuming: true);
    } else {
      _fire(_activePlayer.play());
    }
  }

  @override
  Future<void> pause() async {
    _isPausing = true;
    try {
      if (_isTransitioning) {
        _isCrossfadePaused = true;
        _frozenProgress = _crossfadeProgress;
        if (_crossfadeTimer != null) {
          _crossfadeTimer!.cancel();
          _crossfadeTimer = null;
        }
        _isTransitioning = false;
        final remainingMs = max(
          0,
          (_crossfadeTotalDuration.inMilliseconds * (1.0 - _frozenProgress))
              .round(),
        );
        _emitTransition(
          PlaybackTransitionState(
            isCrossfading: true,
            incomingTitle: _activeCrossfadeIncomingTitle,
            isPaused: true,
            progress: _frozenProgress,
            remainingDuration: Duration(milliseconds: remainingMs),
          ),
        );
        await Future.wait([
          _activePlayer.pause(),
          _inactivePlayer.pause(),
        ]);
      } else {
        await _activePlayer.pause();
      }
    } finally {
      _isPausing = false;
    }
  }

  @override
  Future<void> seek(Duration position) async {
    final wasCrossfading =
        _isTransitioning || _isCrossfadePaused || _frozenProgress > 0.0;
    await _abortCrossfade();
    await _activePlayer.seek(position);
    if (wasCrossfading) {
      _schedulePreloadInactiveSlot(_getNextIndex());
    }
  }

  @override
  Future<void> skipToNext() async {
    await advanceToNext();
  }

  Future<void> advanceToNext() async {
    if (_isSkipping || _isEnded) {
      return;
    }
    _isSkipping = true;
    try {
      final nextIndex = _getNextIndex();
      final wasCrossfading =
          _isTransitioning || _isCrossfadePaused || _frozenProgress > 0.0;
      if (wasCrossfading &&
          nextIndex != null &&
          _inactivePlayer.processingState != ja.ProcessingState.idle) {
        _crossfadeTimer?.cancel();
        _crossfadeTimer = null;
        _isTransitioning = false;
        _isCrossfadePaused = false;
        _frozenProgress = 0.0;
        _crossfadeProgress = 0.0;
        _crossfadeTotalDuration = Duration.zero;
        _lastEmittedProgress = -1.0;
        _activeCrossfadeIncomingTitle = null;
        _emitTransition(PlaybackTransitionState.idle);

        final outgoingPlayer = _activePlayer;
        _currentIndex = nextIndex;
        _isPlayerAActive = !_isPlayerAActive;
        _switchActivePlayer();

        final targetSong = _queue[_currentIndex];
        _currentLoadedSongId = targetSong.id.value;
        await _activePlayer.seek(Duration.zero);
        await _activePlayer.setVolume(
          _effectiveVolume(_isPlayerAActive ? _gainA : _gainB),
        );
        await _activePlayer.play();
        await _stopPlayerIfNeeded(outgoingPlayer);

        mediaItem.add(_toMediaItem(targetSong));
        onQueueAdvanced?.call(_currentIndex);

        _fire(_refreshMediaSessionWindowIfNeeded());
        _schedulePreloadInactiveSlot(_getNextIndex());
        return;
      }

      await _abortCrossfade();
      await _instantSkip();
    } finally {
      _isSkipping = false;
    }
  }

  @override
  Future<void> skipToPrevious() async {
    await advanceToPrevious();
  }

  Future<void> advanceToPrevious() async {
    if (_isSkipping || _isEnded) {
      return;
    }
    _isSkipping = true;
    try {
      await _abortCrossfade();

      final prevIndex = _getPreviousIndex();
      if (prevIndex != null && prevIndex != _currentIndex) {
        final targetSong = _queue[prevIndex];
        final outgoingPlayer = _activePlayer;
        final incomingPlayer = _inactivePlayer;

        try {
          await _loadSongIntoPlayer(incomingPlayer, targetSong);
        } catch (e, st) {
          developer.log(
            'Load failed in advanceToPrevious for "${targetSong.title}": $e',
            name: 'nexo.audio',
            error: e,
            stackTrace: st,
          );
          await _stopPlayerIfNeeded(outgoingPlayer);
          await _stopPlayerIfNeeded(incomingPlayer);
          _currentIndex = prevIndex;
          _currentLoadedSongId = null;
          mediaItem.add(_toMediaItem(targetSong));
          onQueueAdvanced?.call(_currentIndex);
          _fire(_refreshMediaSessionWindowIfNeeded());
          _emitError(_classifyPlaybackError(
            e,
            song: targetSong,
            defaultReason: PlaybackFailureReason.decodeError,
          ));
          return;
        }

        _currentIndex = prevIndex;
        _isPlayerAActive = !_isPlayerAActive;
        _switchActivePlayer();
        _currentLoadedSongId = targetSong.id.value;
        _fire(_activePlayer
            .setVolume(_effectiveVolume(_isPlayerAActive ? _gainA : _gainB)));
        _fire(_activePlayer.play());

        await _stopPlayerIfNeeded(outgoingPlayer);

        mediaItem.add(_toMediaItem(targetSong));
        onQueueAdvanced?.call(_currentIndex);

        _fire(_refreshMediaSessionWindowIfNeeded());
        _schedulePreloadInactiveSlot(_getNextIndex());
      } else {
        await _activePlayer.seek(Duration.zero);
      }
    } finally {
      _isSkipping = false;
    }
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final target = switch (repeatMode) {
      AudioServiceRepeatMode.none => RepeatMode.off,
      AudioServiceRepeatMode.one => RepeatMode.one,
      AudioServiceRepeatMode.all ||
      AudioServiceRepeatMode.group =>
        RepeatMode.all,
    };
    if (target != _repeatMode) {
      if (onSetRepeatMode != null) {
        onSetRepeatMode!.call(target);
      } else {
        onCycleRepeat?.call();
      }
    }
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    if (enabled != _shuffleEnabled) {
      onToggleShuffle?.call();
    }
  }

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    switch (name) {
      case actionLike:
        onToggleLike?.call();
      case actionDislike:
        onToggleDislike?.call();
      case actionShuffle:
        onToggleShuffle?.call();
      case actionRepeat:
        onCycleRepeat?.call();
      case actionClose:
        if (onCloseRequested != null) {
          onCloseRequested!.call();
        } else {
          await stop();
        }
      default:
        return super.customAction(name, extras);
    }
  }

  @override
  Future<void> onTaskRemoved() async {
    CrashLogger.logEvent(
      'audio.lifecycle',
      'onTaskRemoved stop=$_stopOnTaskRemoved playing=${_activePlayer.playing}',
    );
    if (_stopOnTaskRemoved) {
      await stop();
    }
    await super.onTaskRemoved();
  }

  @override
  Future<void> stop() async {
    _cancelPendingPreloadTimer();
    _preloadEpoch++;
    _isEnded = true;
    await _abortCrossfade();
    await _stopPlayerIfNeeded(_activePlayer);
    await _stopPlayerIfNeeded(_inactivePlayer);
    _currentLoadedSongId = null;
    await super.stop();
  }

  void setCrossfadeConfig(CrossfadeConfig config) {
    final previousMode = _config.mode;
    _config = config;
    if (_isTransitioning) {
      unawaited(_abortCrossfade().then((_) {
        if (_config.mode != CrossfadeMode.disabled) {
          _schedulePreloadInactiveSlot(_getNextIndex());
        }
      }));
    } else if (previousMode == CrossfadeMode.disabled &&
        _config.mode != CrossfadeMode.disabled &&
        !_isEnded &&
        _queue.isNotEmpty) {
      _schedulePreloadInactiveSlot(_getNextIndex());
    } else if (_shouldSkipInactivePreload()) {
      _cancelPendingPreloadTimer();
      _preloadEpoch++;
      _fire(_stopPlayerIfNeeded(_inactivePlayer));
    }
  }

  Future<void> setReplayGainConfig(ReplayGainConfig config) async {
    _replayGainConfig = config;
    if (_songA != null) {
      _gainA = _computeSongGain(_songA!);
    }
    if (_songB != null) {
      _gainB = _computeSongGain(_songB!);
    }
    await _applyActivePlayerVolume();
  }

  Future<void> setMasterVolume(double volume) async {
    _masterVolume = volume.clamp(0.0, 1.0);
    await _applyActivePlayerVolume();
  }

  void setPerformanceProfile(PerformanceProfile profile) {
    _performanceProfile = profile;
  }

  @override
  Future<void> setSpeed(double speed) async {
    _currentSpeed = speed;
    await _activePlayer.setSpeed(speed);
    if (_isTransitioning || _isCrossfadePaused) {
      await _inactivePlayer.setSpeed(speed);
    }
  }

  Future<void> setPitch(double pitch) async {
    if (_currentPitch == pitch) {
      return;
    }
    _currentPitch = pitch;
    await _activePlayer.setPitch(pitch);
  }

  Future<void> dispose() async {
    _cancelPendingPreloadTimer();
    _preloadEpoch++;
    await _abortCrossfade();
    _sleepTimer?.cancel();
    await _playerAStateSub?.cancel();
    await _playerBStateSub?.cancel();
    await _positionSub?.cancel();
    await _durationSub?.cancel();
    await _playingSub?.cancel();
    await _playbackEventSub?.cancel();
    await _playingEventSub?.cancel();
    await _positionController.close();
    await _durationController.close();
    await _playingController.close();
    await _completedController.close();
    await _sleepTimerController.close();
    await _errorController.close();
    await _transitionController.close();
    await _playerA.dispose();
    await _playerB.dispose();
  }
}

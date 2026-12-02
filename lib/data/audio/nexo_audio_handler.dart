import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as ja;

import '../../domain/entities/app_preferences.dart';
import '../../domain/entities/crossfade_config.dart';
import '../../domain/entities/repeat_mode.dart';
import '../../domain/entities/song.dart';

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
        _playerB = _JustAudioPlayerAdapter(ja.AudioPlayer());

  @visibleForTesting
  NexoAudioHandler.forTest({
    required NexoAudioPlayerPort playerA,
    required NexoAudioPlayerPort playerB,
  })  : _playerA = playerA,
        _playerB = playerB;

  final NexoAudioPlayerPort _playerA;
  final NexoAudioPlayerPort _playerB;

  bool _isPlayerAActive = true;
  List<Song> _queue = [];
  int _currentIndex = 0;
  RepeatMode _repeatMode = RepeatMode.off;
  int? _currentLoadedSongId;
  double _currentSpeed = 1.0;
  double _currentPitch = 1.0;
  CrossfadeConfig _config = CrossfadeConfig.disabled;
  PerformanceProfile _performanceProfile = PerformanceProfile.balanced;

  Timer? _crossfadeTimer;
  bool _isTransitioning = false;
  bool _isSkipping = false;

  // F1/§10.4: latches the end-of-queue episode. While true, the engine
  // performs no autonomous activity: natural-end events, play(), and
  // skip calls are no-ops, and onQueueEnded fires at most once. The
  // engine KEEPS _currentIndex at the last track (never resets it).
  // Cleared only by an explicit user-driven reload with a valid track
  // index (syncQueue with 0 <= currentIndex < songs.length, or loadDirectly).
  bool _isEnded = false;

  double _crossfadeProgress = 0.0;
  double _frozenProgress = 0.0;
  double _gainA = 1.0;
  double _gainB = 1.0;

  Timer? _sleepTimer;
  final StreamController<Duration?> _sleepTimerController =
      StreamController<Duration?>.broadcast();

  void Function(int newIndex)? onQueueAdvanced;
  VoidCallback? onQueueEnded;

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

  void _fire(Future<dynamic> f) {
    f.catchError((e) {
      developer.log('AudioHandler async error suppressed: $e',
          name: 'nexo.audio');
    });
  }

  Future<void> _stopPlayerIfNeeded(NexoAudioPlayerPort p) async {
    if (p.processingState != ja.ProcessingState.idle || p.playing) {
      await p.stop();
    }
  }

  void init() {
    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: AudioProcessingState.idle,
      playing: false,
    ));

    // F7/§10.2: only the ACTIVE player may declare a natural end.
    // A stale `completed` from the player that just became inactive
    // (crossfade flip or instant skip) must never advance or finish
    // the queue. The flag-clear and the active-player flip inside
    // _completeCrossfade are one synchronous block, so every late
    // completion from the outgoing player necessarily arrives after
    // the flip — when that player is already the inactive one.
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

    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: processingState,
      playing: playing,
      updatePosition: _activePlayer.position,
      bufferedPosition: _activePlayer.bufferedPosition,
      speed: _activePlayer.speed,
      queueIndex: _currentIndex,
    ));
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
    _playbackEventSub =
        _activePlayer.playbackEventStream.listen(_broadcastState);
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

  Future<void> _loadSongIntoPlayer(NexoAudioPlayerPort p, Song song,
      {Duration startAt = Duration.zero}) async {
    try {
      await _stopPlayerIfNeeded(p);

      final startTrim =
          Duration(milliseconds: song.silenceTrim.leadingSilenceMs);
      final endTrim =
          Duration(milliseconds: song.silenceTrim.trailingSilenceMs);
      final effectiveEnd = song.duration - endTrim;

      await p.setFilePath(song.filePath, initialPosition: startAt + startTrim);
      if (startTrim > Duration.zero || endTrim > Duration.zero) {
        await p.setClip(start: startTrim, end: effectiveEnd);
      }

      // FIX: Added .clamp(0.0, 1.0) to prevent audio clipping/saturation on PC
      const double targetDb = -14.0;
      final double? gainDb = song.replayGainTrackDb ?? song.replayGainAlbumDb;
      final double gainFactor = (gainDb != null
              ? pow(10, (gainDb - targetDb) / 20.0).toDouble()
              : 1.0)
          .clamp(0.0, 1.0);
      await p.setVolume(gainFactor);

      if (identical(p, _playerA)) {
        _gainA = gainFactor;
      } else {
        _gainB = gainFactor;
      }

      if (identical(p, _activePlayer)) {
        _currentLoadedSongId = song.id.value;
      }
    } catch (e) {
      developer.log('Error loading song ${song.title}: $e', name: 'nexo.audio');
      rethrow;
    }
  }

  Uri? _getArtUri(String? coverArtPath) {
    if (coverArtPath != null && coverArtPath.isNotEmpty) {
      return Uri.file(coverArtPath);
    }
    return null;
  }

  Future<void> syncQueue(
      List<Song> songs, int currentIndex, RepeatMode repeatMode) async {
    _queue = songs;
    _repeatMode = repeatMode;

    final items = _queue
        .map((song) => MediaItem(
              id: song.id.value.toString(),
              title: song.title,
              artist: song.trackArtistId.value,
              album: song.albumId?.value ?? 'Nexo Audio',
              duration: song.duration,
              artUri: _getArtUri(song.coverArtPath),
            ))
        .toList();

    if (_queue.isEmpty || currentIndex < 0 || currentIndex >= _queue.length) {
      // §10.4: empty, negative (-1 finished queue), or out-of-range indices
      // must keep the engine latched as ended and stop players cleanly
      // without indexing _queue[currentIndex] or reactivating playback.
      _isEnded = true;
      _abortCrossfade();
      await _stopPlayerIfNeeded(_activePlayer);
      await _stopPlayerIfNeeded(_inactivePlayer);
      _currentLoadedSongId = null;
      _currentIndex = _queue.isEmpty ? 0 : _queue.length - 1;
      await updateQueue(items);
      mediaItem.add(null);
      playbackState.add(playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          MediaControl.play,
          MediaControl.skipToNext,
        ],
        processingState: AudioProcessingState.idle,
        playing: false,
        queueIndex: _currentIndex,
      ));
      return;
    }

    // F1/§10.4: explicit sync with a valid index clears the end-of-queue latch.
    _isEnded = false;

    final newCurrentSong = _queue[currentIndex];
    final isSameSong = _currentLoadedSongId == newCurrentSong.id.value;
    _currentIndex = currentIndex;

    await updateQueue(items);
    mediaItem.add(items[_currentIndex]);

    if (!isSameSong) {
      playbackState.add(playbackState.value.copyWith(
        processingState: AudioProcessingState.loading,
      ));
      _abortCrossfade();
      await _loadSongIntoPlayer(_playerA, newCurrentSong);
      _isPlayerAActive = true;
      _switchActivePlayer();
    } else if (_isTransitioning) {
      // F2: abort an active crossfade before reconfiguring or stopping the
      // incoming slot when repeat mode or queue order changes mid-fade.
      _abortCrossfade();
    }

    final nextIndex = _getNextIndex();
    if (nextIndex != null) {
      await _loadSongIntoPlayer(_inactivePlayer, _queue[nextIndex]);
      await _inactivePlayer.pause();
      await _inactivePlayer.setVolume(0.0);
    } else {
      await _stopPlayerIfNeeded(_inactivePlayer);
    }
  }

  Future<void> loadDirectly(Song song,
      {Duration startAt = Duration.zero}) async {
    // F1: explicit load clears the end-of-queue latch.
    _isEnded = false;
    _abortCrossfade();
    _queue = [song];
    _currentIndex = 0;

    final item = MediaItem(
      id: song.id.value.toString(),
      title: song.title,
      artist: song.trackArtistId.value,
      album: song.albumId?.value ?? 'Nexo Audio',
      duration: song.duration,
      artUri: _getArtUri(song.coverArtPath),
    );
    await updateQueue([item]);
    mediaItem.add(item);

    playbackState.add(playbackState.value.copyWith(
      processingState: AudioProcessingState.loading,
    ));

    await _loadSongIntoPlayer(_playerA, song, startAt: startAt);
    _isPlayerAActive = true;
    _switchActivePlayer();
    await _stopPlayerIfNeeded(_playerB);
  }

  void _onNaturalEnd() {
    // F1: the latch makes the end-of-queue episode idempotent — a
    // second completion event can never re-fire onQueueEnded (which
    // would wrap the finished domain queue back to track 0).
    if (_isTransitioning || _isEnded) {
      return;
    }
    if (!_completedController.isClosed) {
      _completedController.add(null);
    }
    _instantSkip();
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
      if (totalSilence > 4000) {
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
    if (_isTransitioning || _config.mode == CrossfadeMode.disabled) {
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

  void _startCrossfade(Duration duration) {
    if (_isTransitioning ||
        _inactivePlayer.processingState == ja.ProcessingState.idle) {
      return;
    }
    _isTransitioning = true;

    final startTime = DateTime.now();
    final startProgress = _frozenProgress > 0.0 ? _frozenProgress : 0.0;
    _frozenProgress = 0.0;

    _fire(_activePlayer.play());
    _fire(_inactivePlayer.play());

    final tickRate = _performanceProfile == PerformanceProfile.eco
        ? const Duration(milliseconds: 50)
        : const Duration(milliseconds: 30);

    _crossfadeTimer = Timer.periodic(tickRate, (timer) {
      final elapsed = DateTime.now().difference(startTime);
      double rawProgress =
          startProgress + (elapsed.inMilliseconds / duration.inMilliseconds);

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

      final double volA = cos(angle) * (_isPlayerAActive ? _gainA : _gainB);
      final double volB = sin(angle) * (_isPlayerAActive ? _gainB : _gainA);

      _fire(_activePlayer.setVolume(volA));
      _fire(_inactivePlayer.setVolume(volB));
    });
  }

  @visibleForTesting
  void completeCrossfadeForTest() => _completeCrossfade();

  void _completeCrossfade() {
    _isTransitioning = false;
    _frozenProgress = 0.0;
    if (_crossfadeTimer != null) {
      _crossfadeTimer!.cancel();
      _crossfadeTimer = null;
    }

    if (!_completedController.isClosed) {
      _completedController.add(null);
    }

    final nextIndex = _getNextIndex();
    if (nextIndex == null) {
      // F2/§10.4: never increment _currentIndex past queue bounds or flip to
      // a stopped player when no next track exists.
      _fire(_stopPlayerIfNeeded(_inactivePlayer));
      if (!_isEnded) {
        _isEnded = true;
        onQueueEnded?.call();
      }
      return;
    }

    _fire(_stopPlayerIfNeeded(_activePlayer));
    _fire(_inactivePlayer.setVolume(_isPlayerAActive ? _gainB : _gainA));

    _currentIndex = nextIndex;
    _isPlayerAActive = !_isPlayerAActive;
    _switchActivePlayer();

    _currentLoadedSongId = _queue[_currentIndex].id.value;
    if (_currentIndex >= 0 && _currentIndex < queue.value.length) {
      mediaItem.add(queue.value[_currentIndex]);
    }
    onQueueAdvanced?.call(_currentIndex);

    final nextNextIndex = _getNextIndex();
    if (nextNextIndex != null) {
      _fire(_loadSongIntoPlayer(_inactivePlayer, _queue[nextNextIndex])
          .then((_) => _inactivePlayer.pause()));
      _fire(_inactivePlayer.setVolume(0.0));
    } else {
      _fire(_stopPlayerIfNeeded(_inactivePlayer));
    }
  }

  void _abortCrossfade() {
    if (_crossfadeTimer != null) {
      _crossfadeTimer!.cancel();
      _crossfadeTimer = null;
    }
    _isTransitioning = false;
    _frozenProgress = 0.0;
    _crossfadeProgress = 0.0;
    _fire(_playerA.setVolume(_isPlayerAActive ? _gainA : 0.0));
    _fire(_playerB.setVolume(_isPlayerAActive ? 0.0 : _gainB));
  }

  Future<void> _instantSkip() async {
    final nextIndex = _getNextIndex();
    if (nextIndex == null) {
      // F1: fire onQueueEnded exactly once per end-of-queue episode.
      // The engine stays alive at the last index until the controller
      // explicitly stops it; the latch suppresses any second event.
      if (!_isEnded) {
        _isEnded = true;
        onQueueEnded?.call();
      }
      return;
    }
    _currentIndex = nextIndex;

    _isPlayerAActive = !_isPlayerAActive;
    _switchActivePlayer();

    _currentLoadedSongId = _queue[_currentIndex].id.value;
    _fire(_activePlayer.setVolume(_isPlayerAActive ? _gainA : _gainB));
    _fire(_activePlayer.play());

    if (_currentIndex < _queue.length && _currentIndex < queue.value.length) {
      mediaItem.add(queue.value[_currentIndex]);
    }
    onQueueAdvanced?.call(_currentIndex);

    final nextNextIndex = _getNextIndex();
    if (nextNextIndex != null) {
      _fire(_loadSongIntoPlayer(_inactivePlayer, _queue[nextNextIndex])
          .then((_) => _inactivePlayer.pause()));
      _fire(_inactivePlayer.setVolume(0.0));
    } else {
      _fire(_stopPlayerIfNeeded(_inactivePlayer));
    }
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
        pause();
      } else if (!_sleepTimerController.isClosed) {
        _sleepTimerController.add(remaining);
      }
    });
  }

  @override
  Future<void> play() async {
    // §10.7: play on a finished/stopped queue is a deliberate no-op.
    // Re-entry happens only through an explicit load (syncQueue /
    // loadDirectly), which clears the latch.
    if (_isEnded) {
      return;
    }
    if (_frozenProgress > 0.0) {
      final crossfadeDur = _getActualCrossfadeDuration();
      _startCrossfade(crossfadeDur);
    } else {
      _fire(_activePlayer.play());
    }
  }

  @override
  Future<void> pause() async {
    if (_isTransitioning) {
      _frozenProgress = _crossfadeProgress;
      if (_crossfadeTimer != null) {
        _crossfadeTimer!.cancel();
      }
      _isTransitioning = false;
      await _activePlayer.pause();
      await _inactivePlayer.pause();
    } else {
      await _activePlayer.pause();
    }
  }

  @override
  Future<void> seek(Duration position) async {
    _abortCrossfade();
    await _activePlayer.seek(position);
  }

  @override
  Future<void> skipToNext() async {
    await advanceToNext();
  }

  Future<void> advanceToNext() async {
    // F1/§10.7: Next on a finished queue is a no-op (the domain's
    // wrap-to-0 from finished is reserved for explicit user actions).
    if (_isSkipping || _isEnded) {
      return;
    }
    _isSkipping = true;
    try {
      _abortCrossfade();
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
      _abortCrossfade();

      final prevIndex = _getPreviousIndex();
      if (prevIndex != null && prevIndex != _currentIndex) {
        await _loadSongIntoPlayer(_inactivePlayer, _queue[prevIndex]);
        _currentIndex = prevIndex;
        _isPlayerAActive = !_isPlayerAActive;
        _switchActivePlayer();
        _currentLoadedSongId = _queue[_currentIndex].id.value;
        _fire(_activePlayer.setVolume(_isPlayerAActive ? _gainA : _gainB));
        _fire(_activePlayer.play());
        if (_currentIndex < queue.value.length) {
          mediaItem.add(queue.value[_currentIndex]);
        }
        onQueueAdvanced?.call(_currentIndex);

        final nextIndex = _getNextIndex();
        if (nextIndex != null) {
          _fire(_loadSongIntoPlayer(
                  _inactivePlayer, _queue[nextNextIndexSafe(nextIndex)])
              .then((_) => _inactivePlayer.pause()));
          _fire(_inactivePlayer.setVolume(0.0));
        } else {
          _fire(_stopPlayerIfNeeded(_inactivePlayer));
        }
      } else {
        await _activePlayer.seek(Duration.zero);
      }
    } finally {
      _isSkipping = false;
    }
  }

  int nextNextIndexSafe(int nextIndex) => nextIndex;

  @override
  Future<void> stop() async {
    // F1: latch BEFORE awaiting the platform stops — a `completed`
    // event already in flight must not resurrect playback after an
    // explicit stop. Cleared only by syncQueue/loadDirectly.
    _isEnded = true;
    _abortCrossfade();
    await _stopPlayerIfNeeded(_activePlayer);
    await _stopPlayerIfNeeded(_inactivePlayer);
    _currentLoadedSongId = null;
    await super.stop();
  }

  void setCrossfadeConfig(CrossfadeConfig config) {
    _config = config;
    if (_isTransitioning) {
      _abortCrossfade();
      final crossfadeDur = _getActualCrossfadeDuration();
      _startCrossfade(crossfadeDur);
    }
  }

  void setPerformanceProfile(PerformanceProfile profile) {
    _performanceProfile = profile;
  }

  @override
  Future<void> setSpeed(double speed) async {
    _currentSpeed = speed;
    await _activePlayer.setSpeed(speed);
  }

  Future<void> setPitch(double pitch) async {
    _currentPitch = pitch;
    await _activePlayer.setPitch(pitch);
  }

  Future<void> dispose() async {
    _abortCrossfade();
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
    await _playerA.dispose();
    await _playerB.dispose();
  }
}

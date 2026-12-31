import 'dart:async';

import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/domain/entities/app_preferences.dart';
import 'package:nexo/domain/entities/crossfade_config.dart';
import 'package:nexo/domain/entities/playback_speed.dart';
import 'package:nexo/domain/entities/playback_transition.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';
import 'package:nexo/domain/entities/replay_gain_config.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/repositories/audio_player_repository.dart';

class FakeAudioPlayerRepository implements AudioPlayerRepository {
  Song? loadedSong;
  Duration? loadedAt;
  bool isResumed = false;
  bool isPaused = false;
  bool isStopped = false;
  Duration? seekedTo;
  PlaybackSpeed? appliedSpeed;
  CrossfadeConfig? appliedCrossfade;
  ReplayGainConfig? appliedReplayGain;
  double? appliedVolume;
  PerformanceProfile? appliedProfile;
  List<Song>? syncedQueue;
  int? syncedIndex;
  RepeatMode? syncedRepeatMode;

  Failure? failWith;
  Failure? failUpdateQueueWith;

  final StreamController<PlaybackFailure> _errorController =
      StreamController<PlaybackFailure>.broadcast();
  final StreamController<bool> _playingController =
      StreamController<bool>.broadcast();
  final StreamController<PlaybackTransitionState> _transitionController =
      StreamController<PlaybackTransitionState>.broadcast();

  void emitError(PlaybackFailure failure) {
    if (!_errorController.isClosed) {
      _errorController.add(failure);
    }
  }

  void emitPlaying(bool isPlaying) {
    if (!_playingController.isClosed) {
      _playingController.add(isPlaying);
    }
  }

  void emitTransition(PlaybackTransitionState transition) {
    if (!_transitionController.isClosed) {
      _transitionController.add(transition);
    }
  }

  @override
  Future<Result<void, Failure>> load(
    Song song, {
    Duration startAt = Duration.zero,
  }) async {
    if (failWith != null) {
      return Err(failWith!);
    }
    loadedSong = song;
    loadedAt =
        startAt + Duration(milliseconds: song.silenceTrim.leadingSilenceMs);
    isResumed = false;
    isStopped = false;
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> resume() async {
    if (failWith != null) {
      return Err(failWith!);
    }
    isResumed = true;
    isPaused = false;
    isStopped = false;
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> pause() async {
    if (failWith != null) {
      return Err(failWith!);
    }
    isPaused = true;
    isResumed = false;
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> stop() async {
    if (failWith != null) {
      return Err(failWith!);
    }
    isPaused = false;
    isResumed = false;
    isStopped = true;
    loadedSong = null;
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> seekTo(Duration position) async {
    if (failWith != null) {
      return Err(failWith!);
    }
    seekedTo = position;
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> setSpeed(PlaybackSpeed speed) async {
    if (failWith != null) {
      return Err(failWith!);
    }
    appliedSpeed = speed;
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> setCrossfade(CrossfadeConfig config) async {
    if (failWith != null) {
      return Err(failWith!);
    }
    appliedCrossfade = config;
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> setReplayGain(ReplayGainConfig config) async {
    if (failWith != null) {
      return Err(failWith!);
    }
    appliedReplayGain = config;
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> setVolume(double volume) async {
    if (failWith != null) {
      return Err(failWith!);
    }
    appliedVolume = volume;
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> setPerformanceProfile(
      PerformanceProfile profile) async {
    if (failWith != null) {
      return Err(failWith!);
    }
    appliedProfile = profile;
    return const Ok(null);
  }

  @override
  Future<Result<Duration, Failure>> getCurrentPosition() async {
    if (failWith != null) {
      return Err(failWith!);
    }
    return Ok(loadedAt ?? Duration.zero);
  }

  @override
  Future<Result<void, Failure>> updateQueue(
    List<Song> songs, {
    required int currentIndex,
    required RepeatMode repeatMode,
  }) async {
    if (failUpdateQueueWith != null) {
      return Err(failUpdateQueueWith!);
    }
    if (failWith != null) {
      return Err(failWith!);
    }
    syncedQueue = songs;
    syncedIndex = currentIndex;
    syncedRepeatMode = repeatMode;
    isStopped = false;
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> advanceToNext() async {
    if (failWith != null) {
      return Err(failWith!);
    }
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> advanceToPrevious() async {
    if (failWith != null) {
      return Err(failWith!);
    }
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> setSleepTimer(Duration? duration) async {
    if (failWith != null) {
      return Err(failWith!);
    }
    return const Ok(null);
  }

  @override
  Stream<Duration> get positionStream => Stream.value(Duration.zero);

  @override
  Stream<Duration?> get durationStream => Stream.value(Duration.zero);

  @override
  Stream<bool> get playingStream => _playingController.stream;

  @override
  Stream<void> get completedStream => const Stream.empty();

  @override
  Stream<Duration?> get sleepTimerStream => const Stream.empty();

  @override
  Stream<PlaybackFailure> get errorStream => _errorController.stream;

  @override
  Stream<PlaybackTransitionState> get transitionStream =>
      _transitionController.stream;
}

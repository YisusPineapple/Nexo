import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/app_preferences.dart';
import '../entities/crossfade_config.dart';
import '../entities/playback_speed.dart';
import '../entities/playback_transition.dart';
import '../entities/repeat_mode.dart';
import '../entities/replay_gain_config.dart';
import '../entities/song.dart';

abstract interface class AudioPlayerRepository {
  Future<Result<void, Failure>> load(Song song,
      {Duration startAt = Duration.zero});
  Future<Result<void, Failure>> resume();
  Future<Result<void, Failure>> pause();
  Future<Result<void, Failure>> stop();
  Future<Result<void, Failure>> seekTo(Duration position);
  Future<Result<void, Failure>> setSpeed(PlaybackSpeed speed);
  Future<Result<void, Failure>> setCrossfade(CrossfadeConfig config);
  Future<Result<void, Failure>> setReplayGain(ReplayGainConfig config);
  Future<Result<void, Failure>> setVolume(double volume);
  Future<Result<void, Failure>> setPerformanceProfile(
      PerformanceProfile profile);
  Future<Result<Duration, Failure>> getCurrentPosition();

  Future<Result<void, Failure>> updateQueue(
    List<Song> songs, {
    required int currentIndex,
    required RepeatMode repeatMode,
  });

  Future<Result<void, Failure>> advanceToNext();
  Future<Result<void, Failure>> advanceToPrevious();

  Future<Result<void, Failure>> setSleepTimer(Duration? duration);

  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<bool> get playingStream;
  Stream<void> get completedStream;
  Stream<Duration?> get sleepTimerStream;
  Stream<PlaybackFailure> get errorStream;
  Stream<PlaybackTransitionState> get transitionStream;
}

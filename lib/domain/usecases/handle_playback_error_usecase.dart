import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/playback_queue.dart';
import '../entities/repeat_mode.dart';
import '../repositories/audio_player_repository.dart';
import '../repositories/playback_repository.dart';
import '../value_objects/queue_id.dart';
import 'use_case.dart';

typedef HandlePlaybackErrorParams = ({
  QueueId queueId,
  PlaybackFailure error,
});

/// Reacts to a [PlaybackFailure] surfaced by the engine per ADR-002:
/// - [PlaybackFailureReason.engineError] is returned as-is without advancing.
/// - [PlaybackFailureReason.decodeError] with [RepeatMode.one] halts rather
///   than retrying the same failing track in a loop.
/// - Otherwise advances [PlaybackQueue], persists it, syncs the FULL queue
///   back to the audio engine via [AudioPlayerRepository.updateQueue] (never
///   truncating the queue via `load`), and resumes playback if a next track
///   exists (or stops cleanly if the queue ended).
///
/// The consecutive-failure circuit breaker (max `min(5, queue.length)`) is
/// stateful across invocations and therefore owned by `PlaybackController`.
final class HandlePlaybackErrorUseCase
    implements UseCase<PlaybackQueue?, HandlePlaybackErrorParams> {
  HandlePlaybackErrorUseCase(
    this._playbackRepository,
    this._audioPlayerRepository,
  );

  final PlaybackRepository _playbackRepository;
  final AudioPlayerRepository _audioPlayerRepository;

  @override
  Future<Result<PlaybackQueue?, Failure>> call(
    HandlePlaybackErrorParams params,
  ) async {
    if (params.error.reason != PlaybackFailureReason.decodeError) {
      return Err(params.error);
    }

    final queueResult = await _playbackRepository.getQueue(params.queueId);
    return queueResult.asyncAndThen((queue) async {
      if (queue.isEmpty || queue.currentIndex < 0) {
        return Ok(queue);
      }

      if (queue.repeatMode == RepeatMode.one) {
        return Err(params.error);
      }

      final advanced = queue.withAdvancedToNext();
      return advanced.asyncAndThen((newQueue) async {
        final saveResult = await _playbackRepository.saveQueue(newQueue);
        return saveResult.asyncAndThen((_) async {
          final nextSong = newQueue.currentSong;
          if (nextSong == null) {
            final stopResult = await _audioPlayerRepository.stop();
            return stopResult.asyncAndThen((_) async => Ok(newQueue));
          }

          final syncResult = await _audioPlayerRepository.updateQueue(
            newQueue.songs,
            currentIndex: newQueue.currentIndex,
            repeatMode: newQueue.repeatMode,
          );
          return syncResult.asyncAndThen((_) async {
            final resumeResult = await _audioPlayerRepository.resume();
            return resumeResult.asyncAndThen((_) async => Ok(newQueue));
          });
        });
      });
    });
  }
}

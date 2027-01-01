import 'dart:math';

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/playback_queue.dart';
import '../repositories/playback_repository.dart';
import '../value_objects/queue_id.dart';
import 'use_case.dart';

typedef ShuffleQueueParams = ({QueueId queueId, bool enable});

/// Toggles true shuffle on a queue (REPRODUCCIÓN §2: shuffles the
/// ENTIRE queue order once, not per-song re-randomization on every
/// track change).
final class ShuffleQueueUseCase
    implements UseCase<PlaybackQueue, ShuffleQueueParams> {
  ShuffleQueueUseCase(this._playbackRepository, {Random? random})
      : _random = random ?? Random();

  final PlaybackRepository _playbackRepository;
  final Random _random;

  @override
  Future<Result<PlaybackQueue, Failure>> call(
    ShuffleQueueParams params,
  ) async {
    final queueResult = await _playbackRepository.getQueue(params.queueId);
    return queueResult.asyncAndThen((queue) async {
      if (queue.isLocked) {
        return const Err(
          ValidationFailure('Queue is locked. Unlock it to change shuffle.'),
        );
      }
      final Result<PlaybackQueue, Failure> mutated;
      if (params.enable) {
        mutated = queue.shuffleEnabled ? Ok(queue) : _shuffle(queue);
      } else {
        mutated = Ok(queue.withShuffleDisabled());
      }
      return mutated.asyncAndThen((newQueue) async {
        final saveResult = await _playbackRepository.saveQueue(newQueue);
        return saveResult.asyncAndThen((_) async => Ok(newQueue));
      });
    });
  }

  Result<PlaybackQueue, Failure> _shuffle(PlaybackQueue queue) {
    if (queue.songs.isEmpty) {
      return Ok(queue);
    }

    final indices = List<int>.generate(queue.songs.length, (i) => i);
    final int newCurrentIndex;

    // Spotify-style shuffle: anchor the currently playing song at index 0,
    // and shuffle the rest of the queue below it.
    if (queue.currentIndex >= 0 && queue.currentIndex < queue.songs.length) {
      indices.remove(queue.currentIndex);

      for (var i = indices.length - 1; i > 0; i--) {
        final j = _random.nextInt(i + 1);
        final tmp = indices[i];
        indices[i] = indices[j];
        indices[j] = tmp;
      }

      indices.insert(0, queue.currentIndex);
      newCurrentIndex = 0;
    } else {
      for (var i = indices.length - 1; i > 0; i--) {
        final j = _random.nextInt(i + 1);
        final tmp = indices[i];
        indices[i] = indices[j];
        indices[j] = tmp;
      }
      newCurrentIndex = -1;
    }

    final shuffledSongs = [for (final i in indices) queue.songs[i]];

    return queue.withShuffleEnabled(
      shuffled: shuffledSongs,
      newCurrentIndex: newCurrentIndex,
    );
  }
}

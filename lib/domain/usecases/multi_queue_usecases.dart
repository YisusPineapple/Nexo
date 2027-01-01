import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/playback_queue.dart';
import '../entities/queue_source.dart';
import '../entities/queue_summary.dart';
import '../repositories/audio_player_repository.dart';
import '../repositories/playback_repository.dart';
import '../value_objects/queue_id.dart';

final class GetQueueSummariesUseCase {
  GetQueueSummariesUseCase(this._playbackRepo);
  final PlaybackRepository _playbackRepo;

  Future<Result<List<QueueSummary>, Failure>> call() {
    return _playbackRepo.getQueueSummaries();
  }
}

typedef OpenQueueParams = ({PlaybackQueue queue, bool asNewTab});

final class OpenQueueUseCase {
  OpenQueueUseCase(this._playbackRepo, this._audioRepo);
  final PlaybackRepository _playbackRepo;
  final AudioPlayerRepository _audioRepo;

  Future<Result<void, Failure>> call(OpenQueueParams params) async {
    var queueToOpen = params.queue;
    var openAsNew = params.asNewTab;

    final summariesResult = await _playbackRepo.getQueueSummaries();
    if (summariesResult.isErr) {
      return Err(
        summariesResult.when(ok: (_) => throw StateError(''), err: (e) => e),
      );
    }
    final existingQueues = summariesResult.valueOrNull!;

    if (!openAsNew) {
      final lastSessionResult = await _playbackRepo.getLastSession();
      final activeQueueId = lastSessionResult.valueOrNull?.activeQueueId;
      if (activeQueueId != null) {
        final activeSummary =
            existingQueues.where((q) => q.id == activeQueueId).firstOrNull;
        if (activeSummary != null && activeSummary.isLocked) {
          // Protect locked queues from accidental replacement by opening in a
          // new tab when capacity allows.
          if (existingQueues.length >= maxConcurrentQueues) {
            return const Err(
              ValidationFailure(
                'Active queue is locked and maximum tabs (5) reached. '
                'Unlock or close a tab first.',
              ),
            );
          }
          openAsNew = true;
          if (existingQueues.any((q) => q.id == queueToOpen.id)) {
            queueToOpen = queueToOpen.withId(
              QueueId(
                '${queueToOpen.id.value}_${DateTime.now().millisecondsSinceEpoch}',
              ),
            );
          }
        } else {
          queueToOpen = queueToOpen.withId(activeQueueId);
        }
      }
    }

    if (openAsNew) {
      final isExisting = existingQueues.any((q) => q.id == queueToOpen.id);
      if (!isExisting && existingQueues.length >= maxConcurrentQueues) {
        return const Err(
          ValidationFailure(
            'Maximum concurrent queues limit reached (5). Please close one first.',
          ),
        );
      }
    }

    final saveResult = await _playbackRepo.saveQueue(queueToOpen);
    if (saveResult.isErr) {
      return saveResult;
    }

    final sessionResult = await _playbackRepo.saveActiveSession((
      activeQueueId: queueToOpen.id,
      position: queueToOpen.position,
    ));
    if (sessionResult.isErr) {
      return sessionResult;
    }

    return _audioRepo.updateQueue(
      queueToOpen.songs,
      currentIndex: queueToOpen.currentIndex,
      repeatMode: queueToOpen.repeatMode,
    );
  }
}

final class SwitchQueueUseCase {
  SwitchQueueUseCase(this._playbackRepo, this._audioRepo);
  final PlaybackRepository _playbackRepo;
  final AudioPlayerRepository _audioRepo;

  Future<Result<PlaybackQueue, Failure>> call(QueueId targetQueueId) async {
    final queueResult = await _playbackRepo.getQueue(targetQueueId);
    return queueResult.asyncAndThen((queue) async {
      final sessionResult = await _playbackRepo.saveActiveSession((
        activeQueueId: queue.id,
        position: queue.position,
      ));
      return sessionResult.asyncAndThen((_) async {
        final syncResult = await _audioRepo.updateQueue(
          queue.songs,
          currentIndex: queue.currentIndex,
          repeatMode: queue.repeatMode,
        );
        return syncResult.asyncAndThen((_) async {
          final song = queue.currentSong;
          if (song != null) {
            await _audioRepo.seekTo(queue.position);
            await _audioRepo.pause();
            return Ok(queue);
          }
          await _audioRepo.stop();
          return Ok(queue);
        });
      });
    });
  }
}

typedef CloseQueueParams = ({QueueId queueIdToClose, QueueId? activeQueueId});

final class CloseQueueUseCase {
  CloseQueueUseCase(this._playbackRepo, this._audioRepo);
  final PlaybackRepository _playbackRepo;
  final AudioPlayerRepository _audioRepo;

  Future<Result<PlaybackQueue?, Failure>> call(CloseQueueParams params) async {
    final targetResult = await _playbackRepo.getQueue(params.queueIdToClose);
    if (targetResult.isOk && targetResult.valueOrNull!.isLocked) {
      return const Err(
        ValidationFailure('Queue is locked. Unlock it before closing.'),
      );
    }

    final deleteResult = await _playbackRepo.deleteQueue(params.queueIdToClose);
    if (deleteResult.isErr) {
      return Err(
        deleteResult.when(ok: (_) => throw StateError(''), err: (e) => e),
      );
    }

    if (params.queueIdToClose == params.activeQueueId) {
      final queuesResult = await _playbackRepo.getQueueSummaries();
      if (queuesResult.isErr) {
        return Err(
          queuesResult.when(ok: (_) => throw StateError(''), err: (e) => e),
        );
      }

      final remainingQueues = queuesResult.valueOrNull!;
      if (remainingQueues.isNotEmpty) {
        final nextQueue = remainingQueues.last;
        final switchUseCase = SwitchQueueUseCase(_playbackRepo, _audioRepo);
        final switchResult = await switchUseCase.call(nextQueue.id);
        return switchResult.map((q) => q);
      } else {
        await _playbackRepo.clearActiveSession();
        await _audioRepo.stop();
        return const Ok(null);
      }
    }
    return const Ok(null);
  }
}

final class DuplicateQueueUseCase {
  DuplicateQueueUseCase(this._playbackRepo);
  final PlaybackRepository _playbackRepo;

  Future<Result<PlaybackQueue, Failure>> call(QueueId sourceQueueId) async {
    final summariesResult = await _playbackRepo.getQueueSummaries();
    if (summariesResult.isErr) {
      return Err(
        summariesResult.when(ok: (_) => throw StateError(''), err: (e) => e),
      );
    }
    final existing = summariesResult.valueOrNull!;
    if (existing.length >= maxConcurrentQueues) {
      return const Err(
        ValidationFailure(
          'Maximum concurrent queues limit reached (5). Please close one first.',
        ),
      );
    }

    final sourceResult = await _playbackRepo.getQueue(sourceQueueId);
    return sourceResult.asyncAndThen((sourceQueue) async {
      final baseName =
          sourceQueue.name ?? _defaultNameForSource(sourceQueue.source);
      final newId = QueueId(
        '${sourceQueue.id.value}_copy_${DateTime.now().millisecondsSinceEpoch}',
      );
      final duplicated = sourceQueue.duplicateAs(
        newId,
        copyName: '$baseName (Copy)',
      );
      final saveResult = await _playbackRepo.saveQueue(duplicated);
      return saveResult.asyncAndThen((_) async => Ok(duplicated));
    });
  }

  static String _defaultNameForSource(QueueSource source) {
    return switch (source) {
      AlbumQueueSource(:final albumName) => albumName,
      ArtistQueueSource(:final artistName) => artistName,
      PlaylistQueueSource(:final playlistName) => playlistName,
      FolderQueueSource(:final folderName) => folderName,
      GenreQueueSource(:final genreName) => genreName,
      ManualQueueSource() => 'Queue',
    };
  }
}

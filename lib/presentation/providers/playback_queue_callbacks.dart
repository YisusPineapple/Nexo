import 'dart:async';

import '../../core/error/failures.dart';
import '../../core/utils/crash_logger.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/playback_queue.dart';
import '../../domain/entities/song.dart';
import 'serialized_task_queue.dart';

typedef QueueCallbackLogEvent = void Function(String category, String message);

/// Applies engine queue callbacks (advanced / ended) to the playback
/// controller's queue state.
///
/// Contract (ADR-001 / §10.1 and §10.3):
/// - BOTH callbacks run through the SAME [SerializedTaskQueue], so an
///   `advanced` event enqueued before `ended` can never commit after it
///   (FIFO).
/// - `ended` is idempotent: a queue already finished (currentIndex -1)
///   is never advanced again.
/// - `advanced` on a finished queue is dropped (stale-event guard).
/// - State is committed synchronously BEFORE awaiting persistence.
/// - If `autoplayEnabled` is active on a finished queue (`RepeatMode.off`),
///   optional [loadAutoplaySongs] and [resumeAutoplayQueue] hooks append local
///   recommendations and continue playback; otherwise normal ADR-001 teardown
///   runs unchanged.
class PlaybackQueueCallbacks {
  PlaybackQueueCallbacks({
    required PlaybackQueue? Function() readQueue,
    required void Function(PlaybackQueue queue) writeQueue,
    required Future<Result<void, Failure>> Function(PlaybackQueue queue)
        saveQueue,
    required Future<Result<void, Failure>> Function() stopEngine,
    Future<List<Song>> Function(PlaybackQueue finishedQueue)? loadAutoplaySongs,
    Future<Result<void, Failure>> Function(PlaybackQueue nextQueue)?
        resumeAutoplayQueue,
    SerializedTaskQueue? serializer,
    QueueCallbackLogEvent logEvent = CrashLogger.logEvent,
  })  : _readQueue = readQueue,
        _writeQueue = writeQueue,
        _saveQueue = saveQueue,
        _stopEngine = stopEngine,
        _loadAutoplaySongs = loadAutoplaySongs,
        _resumeAutoplayQueue = resumeAutoplayQueue,
        _serializer = serializer ?? SerializedTaskQueue(),
        _logEvent = logEvent;

  final PlaybackQueue? Function() _readQueue;
  final void Function(PlaybackQueue queue) _writeQueue;
  final Future<Result<void, Failure>> Function(PlaybackQueue queue) _saveQueue;
  final Future<Result<void, Failure>> Function() _stopEngine;
  final Future<List<Song>> Function(PlaybackQueue finishedQueue)?
      _loadAutoplaySongs;
  final Future<Result<void, Failure>> Function(PlaybackQueue nextQueue)?
      _resumeAutoplayQueue;
  final SerializedTaskQueue _serializer;
  final QueueCallbackLogEvent _logEvent;

  void onAdvanced(int newIndex) {
    unawaited(_serializer.enqueue(() async {
      final currentQueue = _readQueue();
      if (currentQueue == null || currentQueue.currentIndex < 0) {
        return;
      }
      final updated = currentQueue.withCurrentIndex(newIndex);
      if (updated.isOk) {
        final newQueue = updated.valueOrNull!;
        _writeQueue(newQueue);
        final saveResult = await _saveQueue(newQueue);
        saveResult.when(
          ok: (_) {},
          err: (failure) {
            _logEvent(
              'playback.queue_callbacks',
              'onAdvanced: saveQueue failed (${failure.runtimeType})',
            );
          },
        );
      }
    }));
  }

  void onEnded() {
    unawaited(_serializer.enqueue(() async {
      final currentQueue = _readQueue();
      if (currentQueue == null || currentQueue.currentIndex < 0) {
        return;
      }
      // Respect the domain model: withAdvancedToNext() yields
      // currentIndex -1 when the last track ends with RepeatMode.off.
      final updated = currentQueue.withAdvancedToNext();
      if (updated.isOk) {
        final newQueue = updated.valueOrNull!;
        if (newQueue.currentIndex < 0 &&
            currentQueue.autoplayEnabled &&
            _loadAutoplaySongs != null) {
          final extraSongs = await _loadAutoplaySongs(currentQueue);
          if (extraSongs.isNotEmpty) {
            final appended = currentQueue.withAppendedSongs(
              extraSongs,
              newCurrentIndex: currentQueue.songs.length,
            );
            if (appended.isOk &&
                appended.valueOrNull!.songs.length >
                    currentQueue.songs.length) {
              final nextQueue = appended.valueOrNull!;
              _writeQueue(nextQueue);
              final saveResult = await _saveQueue(nextQueue);
              saveResult.when(
                ok: (_) {},
                err: (failure) {
                  _logEvent(
                    'playback.queue_callbacks',
                    'onEnded(autoplay): saveQueue failed (${failure.runtimeType})',
                  );
                },
              );
              if (_resumeAutoplayQueue != null) {
                final resumeResult = await _resumeAutoplayQueue(nextQueue);
                resumeResult.when(
                  ok: (_) {},
                  err: (failure) {
                    _logEvent(
                      'playback.queue_callbacks',
                      'onEnded(autoplay): resume failed (${failure.runtimeType})',
                    );
                  },
                );
              }
              return;
            }
          }
        }

        _writeQueue(newQueue);
        final saveResult = await _saveQueue(newQueue);
        saveResult.when(
          ok: (_) {},
          err: (failure) {
            _logEvent(
              'playback.queue_callbacks',
              'onEnded: saveQueue failed (${failure.runtimeType})',
            );
          },
        );
        // The queue is finished. Stop the engine cleanly so the
        // notification and media session are torn down even if
        // persistence failed.
        final stopResult = await _stopEngine();
        stopResult.when(
          ok: (_) {},
          err: (failure) {
            _logEvent(
              'playback.queue_callbacks',
              'onEnded: stopEngine failed (${failure.runtimeType})',
            );
          },
        );
      }
    }));
  }
}

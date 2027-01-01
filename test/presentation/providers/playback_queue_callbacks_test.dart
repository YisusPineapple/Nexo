import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/playback_queue.dart';
import 'package:nexo/domain/entities/queue_source.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/queue_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:nexo/presentation/providers/playback_queue_callbacks.dart';
import 'package:nexo/presentation/providers/serialized_task_queue.dart';

Song _song(int id) {
  return Song.create(
    id: SongId(id),
    title: 'Title $id',
    trackArtistId: const ArtistId('artist-1'),
    duration: const Duration(minutes: 3),
    filePath: '/music/$id.mp3',
    format: AudioFormat.mp3,
    fileSizeBytes: 1000,
    dateAddedUtc: DateTime.utc(2026, 1, 1),
  ).valueOrNull!;
}

PlaybackQueue _queue({
  required int songCount,
  required int currentIndex,
  RepeatMode repeatMode = RepeatMode.off,
  bool autoplayEnabled = false,
}) {
  return PlaybackQueue.create(
    id: const QueueId('q1'),
    songs: List.generate(songCount, (i) => _song(i + 1)),
    currentIndex: currentIndex,
    repeatMode: repeatMode,
    autoplayEnabled: autoplayEnabled,
    source: const ManualQueueSource(),
  ).valueOrNull!;
}

/// In-memory harness around [PlaybackQueueCallbacks]. The serializer is
/// exposed so tests can append a no-op barrier task: FIFO guarantees it
/// completes only after every previously enqueued callback task ran.
class _Harness {
  _Harness(
    PlaybackQueue? initial, {
    Future<List<Song>> Function(PlaybackQueue finishedQueue)? loadAutoplaySongs,
  }) : current = initial {
    callbacks = PlaybackQueueCallbacks(
      readQueue: () => current,
      writeQueue: (queue) {
        current = queue;
        writes.add(queue);
      },
      saveQueue: (queue) async {
        saves.add(queue);
        saveStarted = true;
        final gate = saveGate;
        if (gate != null) {
          await gate.future;
        }
        return saveResult;
      },
      stopEngine: () async {
        stops++;
        return stopResult;
      },
      loadAutoplaySongs: loadAutoplaySongs,
      resumeAutoplayQueue: (nextQueue) async {
        autoplayResumes.add(nextQueue);
        return const Ok(null);
      },
      serializer: serializer,
      logEvent: (category, message) {
        logs.add((category: category, message: message));
      },
    );
  }

  PlaybackQueue? current;
  late final PlaybackQueueCallbacks callbacks;
  final SerializedTaskQueue serializer = SerializedTaskQueue();
  final List<PlaybackQueue> writes = [];
  final List<PlaybackQueue> saves = [];
  final List<PlaybackQueue> autoplayResumes = [];
  final List<({String category, String message})> logs = [];
  int stops = 0;
  bool saveStarted = false;
  Completer<void>? saveGate;
  Result<void, Failure> saveResult = const Ok(null);
  Result<void, Failure> stopResult = const Ok(null);

  Future<void> settle() => serializer.enqueue(() async {});
}

void main() {
  group('PlaybackQueueCallbacks — happy path', () {
    test('advanced commits the new index and persists it', () async {
      final h = _Harness(_queue(songCount: 3, currentIndex: 0));
      h.callbacks.onAdvanced(1);
      await h.settle();
      expect(h.current!.currentIndex, 1);
      expect(h.saves.single.currentIndex, 1);
      expect(h.stops, 0);
      expect(h.logs, isEmpty);
    });

    test('ended on the last track finishes the queue and stops once', () async {
      final h = _Harness(_queue(songCount: 2, currentIndex: 1));
      h.callbacks.onEnded();
      await h.settle();
      expect(h.current!.currentIndex, -1);
      expect(h.saves.single.currentIndex, -1);
      expect(h.stops, 1);
      expect(h.logs, isEmpty);
    });
  });

  group('PlaybackQueueCallbacks — F1 regression (phantom track 1)', () {
    test('double ended is idempotent: a finished queue never wraps to 0',
        () async {
      final h = _Harness(_queue(songCount: 2, currentIndex: 1));
      h.callbacks.onEnded();
      await h.settle();
      expect(h.current!.currentIndex, -1);
      final savesAfterFirst = h.saves.length;

      h.callbacks.onEnded();
      await h.settle();
      expect(h.current!.currentIndex, -1,
          reason: 'A second ended event must be a no-op on a finished '
              'queue. currentIndex 0 here is the exact F1 phantom.');
      expect(h.saves.length, savesAfterFirst);
      expect(h.stops, 1);
    });

    test('advanced on a finished queue is dropped', () async {
      final h = _Harness(_queue(songCount: 2, currentIndex: 1));
      h.callbacks.onEnded();
      await h.settle();
      final savesAfterEnd = h.saves.length;

      h.callbacks.onAdvanced(0);
      await h.settle();
      expect(h.current!.currentIndex, -1,
          reason: 'A stale advanced event must not resurrect a finished '
              'queue via withCurrentIndex.');
      expect(h.saves.length, savesAfterEnd);
    });

    test('ended commits state BEFORE persistence completes', () async {
      final h = _Harness(_queue(songCount: 2, currentIndex: 1));
      h.saveGate = Completer<void>();

      h.callbacks.onEnded();
      await pumpEventQueue();

      expect(h.saveStarted, isTrue);
      expect(h.current!.currentIndex, -1,
          reason: 'State must be committed synchronously before the '
              'awaited save, so any event reading state during the '
              'save window sees the finished queue, not the stale one.');
      expect(h.stops, 0, reason: 'stop waits for the save to land');

      h.saveGate!.complete();
      await h.settle();
      expect(h.stops, 1);
    });

    test(
        'advanced enqueued before ended commits first (shared FIFO) — '
        'no paused phantom at the last track', () async {
      final h = _Harness(_queue(songCount: 3, currentIndex: 1));
      h.saveGate = Completer<void>();

      h.callbacks.onAdvanced(2);
      await pumpEventQueue();
      expect(h.saveStarted, isTrue);
      expect(h.current!.currentIndex, 2);

      h.callbacks.onEnded();
      await pumpEventQueue();
      expect(h.stops, 0,
          reason: 'ended must wait for the in-flight advanced task');

      h.saveGate!.complete();
      await h.settle();
      expect(h.current!.currentIndex, -1,
          reason: 'FIFO: advanced commits 2, then ended reads 2 and '
              'finishes the queue. Any other final index means the '
              'callbacks were not serialized together.');
      expect(h.saves.map((q) => q.currentIndex).toList(), [2, -1]);
      expect(h.stops, 1);
    });
  });

  group(
      'PlaybackQueueCallbacks — Fix 5 (Err logging without blocking teardown)',
      () {
    test('onEnded logs saveQueue Err without leaking sensitive details',
        () async {
      final h = _Harness(_queue(songCount: 2, currentIndex: 1))
        ..saveResult = const Err(
          UnexpectedFailure('/secret/music/path failure'),
        );

      h.callbacks.onEnded();
      await h.settle();

      expect(h.logs, hasLength(1));
      expect(h.logs.single.category, 'playback.queue_callbacks');
      expect(h.logs.single.message, contains('saveQueue'));
      expect(h.logs.single.message, contains('UnexpectedFailure'));
      expect(h.logs.single.message, isNot(contains('/secret/music/path')));
    });

    test('onEnded still executes stopEngine when saveQueue returns Err',
        () async {
      final h = _Harness(_queue(songCount: 2, currentIndex: 1))
        ..saveResult = const Err(UnexpectedFailure('db write error'));

      h.callbacks.onEnded();
      await h.settle();

      expect(h.current!.currentIndex, -1);
      expect(h.stops, 1);
      expect(h.logs, hasLength(1));
    });

    test('onEnded logs stopEngine Err without throwing', () async {
      final h = _Harness(_queue(songCount: 2, currentIndex: 1))
        ..stopResult = const Err(
          PlaybackFailure(
            'stop failed',
            reason: PlaybackFailureReason.engineError,
          ),
        );

      h.callbacks.onEnded();
      await h.settle();

      expect(h.stops, 1);
      expect(h.logs, hasLength(1));
      expect(h.logs.single.category, 'playback.queue_callbacks');
      expect(h.logs.single.message, contains('stopEngine'));
      expect(h.logs.single.message, contains('PlaybackFailure'));
    });

    test(
        'onAdvanced logs saveQueue Err, keeps committed state, and keeps '
        'serializer healthy for later callbacks', () async {
      final h = _Harness(_queue(songCount: 3, currentIndex: 0))
        ..saveResult = const Err(UnexpectedFailure('db write error'));

      h.callbacks.onAdvanced(1);
      await h.settle();

      expect(h.current!.currentIndex, 1);
      expect(h.logs, hasLength(1));
      expect(h.logs.single.category, 'playback.queue_callbacks');
      expect(h.logs.single.message, contains('onAdvanced'));
      expect(h.logs.single.message, contains('saveQueue'));
      expect(h.logs.single.message, contains('UnexpectedFailure'));

      h.saveResult = const Ok(null);
      h.callbacks.onAdvanced(2);
      await h.settle();
      expect(h.current!.currentIndex, 2);
    });
  });

  group('PlaybackQueueCallbacks — local autoplay', () {
    test('appends autoplay songs and resumes without stopping when enabled',
        () async {
      final h = _Harness(
        _queue(songCount: 2, currentIndex: 1, autoplayEnabled: true),
        loadAutoplaySongs: (_) async => [_song(10), _song(11)],
      );

      h.callbacks.onEnded();
      await h.settle();

      expect(h.stops, 0);
      expect(h.current!.songs.map((s) => s.id.value).toList(), [1, 2, 10, 11]);
      expect(h.current!.currentIndex, 2);
      expect(h.autoplayResumes, hasLength(1));
    });

    test('falls back to ADR-001 queue end when autoplay returns empty',
        () async {
      final h = _Harness(
        _queue(songCount: 2, currentIndex: 1, autoplayEnabled: true),
        loadAutoplaySongs: (_) async => const [],
      );

      h.callbacks.onEnded();
      await h.settle();

      expect(h.current!.currentIndex, -1);
      expect(h.stops, 1);
      expect(h.autoplayResumes, isEmpty);
    });
  });

  group('PlaybackQueueCallbacks — null state', () {
    test('ended with no active queue is a no-op', () async {
      final h = _Harness(null);
      h.callbacks.onEnded();
      await h.settle();
      expect(h.writes, isEmpty);
      expect(h.saves, isEmpty);
      expect(h.stops, 0);
      expect(h.logs, isEmpty);
    });

    test('advanced with no active queue is a no-op', () async {
      final h = _Harness(null);
      h.callbacks.onAdvanced(0);
      await h.settle();
      expect(h.writes, isEmpty);
      expect(h.saves, isEmpty);
      expect(h.logs, isEmpty);
    });
  });
}

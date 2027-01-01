import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/playback_queue.dart';
import 'package:nexo/domain/entities/queue_source.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/queue_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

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

void main() {
  group('PlaybackQueue.create', () {
    test('defaults currentIndex to -1 for an empty queue', () {
      final result = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: const [],
        source: const ManualQueueSource(),
      );
      expect(result.valueOrNull?.currentIndex, -1);
      expect(result.valueOrNull?.isEmpty, isTrue);
    });

    test('rejects an out-of-bounds currentIndex', () {
      final result = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1)],
        currentIndex: 5,
        source: const ManualQueueSource(),
      );
      expect(result.isErr, isTrue);
    });

    test('currentSong returns the song at currentIndex', () {
      final a = _song(1);
      final b = _song(2);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a, b],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.currentSong, b);
    });
  });

  group('PlaybackQueue.withSongMoved', () {
    test('moves a song forward and shifts a tracked index correctly', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2), _song(3)],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final moved = queue.withSongMoved(oldIndex: 0, newIndex: 2).valueOrNull!;

      expect(moved.songs.map((s) => s.id.value), [2, 3, 1]);
      expect(moved.currentIndex, 0);
    });

    test('moves a song backward and shifts a tracked index correctly', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2), _song(3)],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final moved = queue.withSongMoved(oldIndex: 2, newIndex: 0).valueOrNull!;

      expect(moved.songs.map((s) => s.id.value), [3, 1, 2]);
      expect(moved.currentIndex, 2);
    });

    test('moving the currently-playing song follows it to newIndex', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2), _song(3)],
        currentIndex: 0,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final moved = queue.withSongMoved(oldIndex: 0, newIndex: 2).valueOrNull!;

      expect(moved.currentIndex, 2);
      expect(moved.currentSong?.id.value, 1);
    });

    test('tracks the correct occurrence even with a duplicated song', () {
      final a = _song(1);
      final b = _song(2);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a, b, a],
        currentIndex: 2,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final moved = queue.withSongMoved(oldIndex: 1, newIndex: 0).valueOrNull!;

      expect(moved.currentIndex, 2);
    });

    test('rejects an out-of-bounds oldIndex or newIndex', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1)],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.withSongMoved(oldIndex: 5, newIndex: 0).isErr, isTrue);
      expect(queue.withSongMoved(oldIndex: 0, newIndex: 5).isErr, isTrue);
    });
  });

  group('PlaybackQueue shuffle', () {
    test('withShuffleEnabled snapshots pre-shuffle order and index', () {
      final a = _song(1);
      final b = _song(2);
      final c = _song(3);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a, b, c],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final shuffled = queue.withShuffleEnabled(
          shuffled: [c, a, b], newCurrentIndex: 2).valueOrNull!;

      expect(shuffled.songs, [c, a, b]);
      expect(shuffled.currentIndex, 2);
      expect(shuffled.shuffleEnabled, isTrue);
    });

    test('withShuffleDisabled restores the exact pre-shuffle state', () {
      final a = _song(1);
      final b = _song(2);
      final c = _song(3);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a, b, c],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final shuffled = queue.withShuffleEnabled(
          shuffled: [c, a, b], newCurrentIndex: 2).valueOrNull!;
      final restored = shuffled.withShuffleDisabled();

      expect(restored.songs, [a, b, c]);
      expect(restored.currentIndex, 1);
      expect(restored.shuffleEnabled, isFalse);
    });

    test('withShuffleEnabled rejects a shuffled list of the wrong length', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final result = queue.withShuffleEnabled(
        shuffled: [_song(1)],
        newCurrentIndex: 0,
      );
      expect(result.isErr, isTrue);
    });
  });

  group('PlaybackQueue.withRepeatMode / withCurrentIndex', () {
    test('withRepeatMode changes only repeatMode', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1)],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final updated = queue.withRepeatMode(RepeatMode.all);

      expect(updated.repeatMode, RepeatMode.all);
      expect(updated.songs, queue.songs);
    });

    test('withCurrentIndex rejects an empty queue', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: const [],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.withCurrentIndex(0).isErr, isTrue);
    });
  });

  group('PlaybackQueue equality', () {
    test('two queues with the same id are equal regardless of songs', () {
      final q1 = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1)],
        source: const ManualQueueSource(),
      ).valueOrNull!;
      final q2 = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(2), _song(3)],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(q1, equals(q2));
    });
  });

  group('PlaybackQueue.withAdvancedToNext', () {
    test('advances to the next index in the common case', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2), _song(3)],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.withAdvancedToNext().valueOrNull?.currentIndex, 1);
    });

    test('RepeatMode.one stays on the same song', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        repeatMode: RepeatMode.one,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.withAdvancedToNext().valueOrNull?.currentIndex, 0);
    });

    test('RepeatMode.all wraps to the first song at the end', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        currentIndex: 1,
        repeatMode: RepeatMode.all,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.withAdvancedToNext().valueOrNull?.currentIndex, 0);
    });

    test('RepeatMode.off reaching the end sets currentIndex to -1', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final advanced = queue.withAdvancedToNext().valueOrNull!;
      expect(advanced.currentIndex, -1);
      expect(advanced.isEmpty, isFalse);
    });

    test('advancing again from a finished queue wraps back to the start', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final finished = queue.withAdvancedToNext().valueOrNull!;
      final again = finished.withAdvancedToNext().valueOrNull!;
      expect(again.currentIndex, 0);
    });

    test('rejects advancing an empty queue', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: const [],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.withAdvancedToNext().isErr, isTrue);
    });
  });

  group('PlaybackQueue.withAdvancedToPrevious', () {
    test('decrements to the previous index in the common case', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.withAdvancedToPrevious().valueOrNull?.currentIndex, 0);
    });

    test(
        'RepeatMode.off at the first song restarts it rather than '
        'stopping', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.withAdvancedToPrevious().valueOrNull?.currentIndex, 0);
    });

    test('RepeatMode.all wraps to the last song from the first', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        repeatMode: RepeatMode.all,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.withAdvancedToPrevious().valueOrNull?.currentIndex, 1);
    });

    test('from a finished queue, previous resumes at the last song', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final finished = queue.withAdvancedToNext().valueOrNull!;
      expect(finished.currentIndex, -1);
      expect(finished.withAdvancedToPrevious().valueOrNull?.currentIndex, 1);
    });
  });

  group('PlaybackQueue.withShuffleEnabled edge cases', () {
    test('still rejects a genuinely out-of-bounds newCurrentIndex', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final result = queue.withShuffleEnabled(
        shuffled: [_song(2), _song(1)],
        newCurrentIndex: 5,
      );
      expect(result.isErr, isTrue);
    });

    test(
        'accepts newCurrentIndex -1 when shuffling an already-finished '
        'queue', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;
      final finished = queue.withAdvancedToNext().valueOrNull!;

      final result = finished.withShuffleEnabled(
        shuffled: [_song(2), _song(1)],
        newCurrentIndex: -1,
      );
      expect(result.isOk, isTrue);
      expect(result.valueOrNull?.currentIndex, -1);
    });
  });

  group('Multi-Queue overhaul rules', () {
    test('allowDuplicates: false blocks adding duplicate tracks next or last',
        () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        allowDuplicates: false,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final nextErr = queue.withSongAddedNext(_song(1));
      expect(nextErr.isErr, isTrue);
      expect(nextErr.when(ok: (_) => null, err: (e) => e),
          isA<ValidationFailure>());

      final lastErr = queue.withSongAddedLast(_song(2));
      expect(lastErr.isErr, isTrue);

      final addedOk = queue.withSongAddedLast(_song(3));
      expect(addedOk.isOk, isTrue);
      expect(addedOk.valueOrNull!.songs.map((s) => s.id.value), [1, 2, 3]);
    });

    test('isLocked blocks reorder, remove, clear, deduplicate, and shuffle',
        () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2), _song(1)],
        isLocked: true,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.withSongMoved(oldIndex: 0, newIndex: 1).isErr, isTrue);
      expect(queue.withSongRemovedAt(0).isErr, isTrue);
      expect(queue.withSongInsertedAt(0, _song(3)).isErr, isTrue);
      expect(queue.withCleared().isErr, isTrue);
      expect(queue.withDuplicatesRemoved().isErr, isTrue);
      expect(
        queue.withShuffleEnabled(
          shuffled: [_song(2), _song(1), _song(1)],
          newCurrentIndex: 0,
        ).isErr,
        isTrue,
      );
    });

    test('albumStraightThrough blocks shuffle', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        albumStraightThrough: true,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final res = queue.withShuffleEnabled(
        shuffled: [_song(2), _song(1)],
        newCurrentIndex: 1,
      );
      expect(res.isErr, isTrue);
    });

    test('withDuplicatesRemoved keeps active occurrence and updates index', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2), _song(1), _song(3), _song(2)],
        currentIndex: 2, // second occurrence of song 1 is currently playing
        source: const ManualQueueSource(),
      ).valueOrNull!;

      expect(queue.duplicateCount, 2);

      final deduped = queue.withDuplicatesRemoved().valueOrNull!;
      expect(deduped.songs.map((s) => s.id.value).toList(), [2, 1, 3]);
      expect(deduped.currentIndex, 1);
      expect(deduped.currentSong?.id.value, 1);
      expect(deduped.duplicateCount, 0);
    });

    test('withSongRemovedAt shifts currentIndex and clears on last song', () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2), _song(3)],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final removedBefore = queue.withSongRemovedAt(0).valueOrNull!;
      expect(removedBefore.songs.map((s) => s.id.value), [2, 3]);
      expect(removedBefore.currentIndex, 0);

      final removedCurrent = removedBefore.withSongRemovedAt(0).valueOrNull!;
      expect(removedCurrent.songs.map((s) => s.id.value), [3]);
      expect(removedCurrent.currentIndex, 0);

      final removedLast = removedCurrent.withSongRemovedAt(0).valueOrNull!;
      expect(removedLast.isEmpty, isTrue);
      expect(removedLast.currentIndex, -1);
    });

    test('withAppendedSongs filters duplicates when allowDuplicates is false',
        () {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        allowDuplicates: false,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      final appended = queue.withAppendedSongs(
        [_song(2), _song(3), _song(3)],
        newCurrentIndex: 2,
      ).valueOrNull!;

      expect(appended.songs.map((s) => s.id.value), [1, 2, 3]);
      expect(appended.currentIndex, 2);
    });
  });
}

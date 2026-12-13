import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/playback_queue.dart';
import 'package:nexo/domain/entities/queue_source.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/usecases/handle_playback_error_usecase.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/queue_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

import '../repositories/fakes/fake_audio_player_repository.dart';
import '../repositories/fakes/fake_playback_repository.dart';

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
  group('HandlePlaybackErrorUseCase', () {
    test(
        'decodeError auto-skips to the next song, syncs the full queue via '
        'updateQueue, and resumes', () async {
      final s1 = _song(1);
      final s2 = _song(2);
      final s3 = _song(3);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [s1, s2, s3],
        source: const ManualQueueSource(),
      ).valueOrNull!;
      final playbackRepo = FakePlaybackRepository(initialQueues: [queue]);
      final audioRepo = FakeAudioPlayerRepository();
      final useCase = HandlePlaybackErrorUseCase(playbackRepo, audioRepo);

      final result = await useCase.call((
        queueId: const QueueId('q1'),
        error: const PlaybackFailure(
          'bad file',
          reason: PlaybackFailureReason.decodeError,
        ),
      ));

      expect(result.valueOrNull?.currentIndex, 1);
      expect(audioRepo.loadedSong, isNull);
      expect(audioRepo.syncedQueue, [s1, s2, s3]);
      expect(audioRepo.syncedIndex, 1);
      expect(audioRepo.isResumed, isTrue);
    });

    test('decodeError at the last song stops cleanly without resuming',
        () async {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1)],
        source: const ManualQueueSource(),
      ).valueOrNull!;
      final playbackRepo = FakePlaybackRepository(initialQueues: [queue]);
      final audioRepo = FakeAudioPlayerRepository();
      final useCase = HandlePlaybackErrorUseCase(playbackRepo, audioRepo);

      final result = await useCase.call((
        queueId: const QueueId('q1'),
        error: const PlaybackFailure(
          'bad file',
          reason: PlaybackFailureReason.decodeError,
        ),
      ));

      expect(result.valueOrNull?.currentIndex, -1);
      expect(audioRepo.isStopped, isTrue);
      expect(audioRepo.isResumed, isFalse);
      expect(audioRepo.loadedSong, isNull);
    });

    test('decodeError with RepeatMode.one returns Err without looping',
        () async {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        repeatMode: RepeatMode.one,
        source: const ManualQueueSource(),
      ).valueOrNull!;
      final playbackRepo = FakePlaybackRepository(initialQueues: [queue]);
      final audioRepo = FakeAudioPlayerRepository();
      final useCase = HandlePlaybackErrorUseCase(playbackRepo, audioRepo);
      const error = PlaybackFailure(
        'bad repeated file',
        reason: PlaybackFailureReason.decodeError,
      );

      final result = await useCase.call((
        queueId: const QueueId('q1'),
        error: error,
      ));

      expect(result.isErr, isTrue);
      expect(result.when(ok: (_) => null, err: (e) => e), error);
      expect(audioRepo.syncedQueue, isNull);
      expect(audioRepo.isResumed, isFalse);

      final unchanged = await playbackRepo.getQueue(const QueueId('q1'));
      expect(unchanged.valueOrNull?.currentIndex, 0);
    });

    test('decodeError on already-finished queue is a no-op', () async {
      final active = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1)],
        source: const ManualQueueSource(),
      ).valueOrNull!;
      final finished = active.withAdvancedToNext().valueOrNull!;
      final playbackRepo = FakePlaybackRepository(initialQueues: [finished]);
      final audioRepo = FakeAudioPlayerRepository();
      final useCase = HandlePlaybackErrorUseCase(playbackRepo, audioRepo);

      final result = await useCase.call((
        queueId: const QueueId('q1'),
        error: const PlaybackFailure(
          'stale error',
          reason: PlaybackFailureReason.decodeError,
        ),
      ));

      expect(result.isOk, isTrue);
      expect(result.valueOrNull?.currentIndex, -1);
      expect(audioRepo.isResumed, isFalse);
      expect(audioRepo.syncedQueue, isNull);
    });

    test('engineError is returned as-is, without touching the queue', () async {
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [_song(1), _song(2)],
        source: const ManualQueueSource(),
      ).valueOrNull!;
      final playbackRepo = FakePlaybackRepository(initialQueues: [queue]);
      final audioRepo = FakeAudioPlayerRepository();
      final useCase = HandlePlaybackErrorUseCase(playbackRepo, audioRepo);
      const error = PlaybackFailure(
        'device disappeared',
        reason: PlaybackFailureReason.engineError,
      );

      final result =
          await useCase.call((queueId: const QueueId('q1'), error: error));

      expect(result.when(ok: (_) => null, err: (e) => e), error);
      expect(audioRepo.loadedSong, isNull);
      expect(audioRepo.syncedQueue, isNull);

      final unchanged = await playbackRepo.getQueue(const QueueId('q1'));
      expect(unchanged.valueOrNull?.currentIndex, 0);
    });
  });
}

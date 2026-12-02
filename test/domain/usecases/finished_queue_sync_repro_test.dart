import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/playback_queue.dart';
import 'package:nexo/domain/entities/queue_source.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/usecases/multi_queue_usecases.dart';
import 'package:nexo/domain/usecases/play_queue_usecase.dart';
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

PlaybackQueue _queueAtLastTrack(String id) {
  return PlaybackQueue.create(
    id: QueueId(id),
    songs: [_song(1), _song(2)],
    currentIndex: 1,
    repeatMode: RepeatMode.off,
    source: const ManualQueueSource(),
  ).valueOrNull!;
}

class _RecordingAudioPlayerRepository extends FakeAudioPlayerRepository {
  final List<({int songCount, int currentIndex, RepeatMode repeatMode})>
      updateQueueCalls = [];
  int stopCallCount = 0;

  @override
  Future<Result<void, Failure>> updateQueue(
    List<Song> songs, {
    required int currentIndex,
    required RepeatMode repeatMode,
  }) async {
    updateQueueCalls.add((
      songCount: songs.length,
      currentIndex: currentIndex,
      repeatMode: repeatMode,
    ));
    return super.updateQueue(
      songs,
      currentIndex: currentIndex,
      repeatMode: repeatMode,
    );
  }

  @override
  Future<Result<void, Failure>> stop() async {
    stopCallCount++;
    return super.stop();
  }
}

void main() {
  group('Finished queue sync contract — Domain use cases', () {
    test(
        'PlayQueueUseCase.skipNext at end of RepeatMode.off queue syncs '
        'currentIndex = -1 cleanly and completes with Ok', () async {
      final queue = _queueAtLastTrack('q1');
      final playbackRepo = FakePlaybackRepository(initialQueues: [queue]);
      final audioRepo = _RecordingAudioPlayerRepository();
      final useCase = PlayQueueUseCase(playbackRepo, audioRepo);

      final result = await useCase.skipNext(const QueueId('q1'));

      expect(audioRepo.updateQueueCalls.map((c) => c.currentIndex), [-1]);
      expect(result.isOk, isTrue);
      expect(result.valueOrNull?.currentIndex, -1);
      expect(audioRepo.loadedSong, isNull);
    });

    test(
        'SwitchQueueUseCase switching to a finished queue syncs '
        'currentIndex = -1 and reaches stop()', () async {
      final finished =
          _queueAtLastTrack('q_done').withAdvancedToNext().valueOrNull!;
      expect(finished.currentIndex, -1);

      final playbackRepo = FakePlaybackRepository(initialQueues: [finished]);
      final audioRepo = _RecordingAudioPlayerRepository();
      final useCase = SwitchQueueUseCase(playbackRepo, audioRepo);

      final result = await useCase.call(const QueueId('q_done'));

      expect(audioRepo.updateQueueCalls.map((c) => c.currentIndex), [-1]);
      expect(result.isOk, isTrue);
      expect(result.valueOrNull?.currentIndex, -1);
      expect(audioRepo.stopCallCount, 1);
    });
  });
}

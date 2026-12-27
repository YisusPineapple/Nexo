import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/data/audio/nexo_audio_handler.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/queue_source.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:nexo/presentation/providers/lyrics_provider.dart';
import 'package:nexo/presentation/providers/playback_providers.dart';
import 'package:nexo/presentation/providers/repository_providers.dart';

import '../../domain/repositories/fakes/fake_audio_player_repository.dart';
import '../../domain/repositories/fakes/fake_playback_repository.dart';
import '../../domain/repositories/fakes/fake_song_repository.dart';

final class _SpySongRepository extends FakeSongRepository {
  (SongId, int)? lastUpdatedOffset;

  @override
  Future<Result<void, Failure>> updateLyricOffset(
    SongId songId,
    int offsetMs,
  ) async {
    lastUpdatedOffset = (songId, offsetMs);
    return const Ok(null);
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('LyricOffsetNotifier', () {
    test(
        'updateOffset updates in-memory queue song and persists to DB so '
        'rebuilding does not read stale offset', () async {
      final song = Song.create(
        id: const SongId(1),
        title: 'Track 1',
        trackArtistId: const ArtistId('Artist'),
        duration: const Duration(minutes: 3),
        filePath: '/music/1.mp3',
        format: AudioFormat.mp3,
        fileSizeBytes: 1000,
        dateAddedUtc: DateTime.utc(2026, 1, 1),
      ).valueOrNull!;

      final songRepo = _SpySongRepository();
      final audioRepo = FakeAudioPlayerRepository();
      final playbackRepo = FakePlaybackRepository();
      final handler = NexoAudioHandler();

      final container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(songRepo),
          audioPlayerRepositoryProvider.overrideWithValue(audioRepo),
          playbackRepositoryProvider.overrideWithValue(playbackRepo),
          audioHandlerProvider.overrideWithValue(handler),
        ],
      );

      try {
        await container.read(playbackControllerProvider.future);
        await container.read(playbackControllerProvider.notifier).playSongs(
              queueIdStr: 'test_queue',
              songs: [song],
              startIndex: 0,
              source: const ManualQueueSource(),
            );

        expect(container.read(lyricOffsetProvider), 0);

        await container.read(lyricOffsetProvider.notifier).updateOffset(400);

        expect(container.read(lyricOffsetProvider), 400);
        expect(
          container
              .read(playbackControllerProvider)
              .valueOrNull
              ?.currentSong
              ?.lyricOffsetMs,
          400,
        );
        expect(songRepo.lastUpdatedOffset, (const SongId(1), 400));

        // Rebuilding the notifier must read 400 from the active queue song.
        container.invalidate(lyricOffsetProvider);
        expect(container.read(lyricOffsetProvider), 400);
      } finally {
        container.dispose();
        try {
          await handler.dispose();
        } catch (_) {}
      }
    });
  });
}

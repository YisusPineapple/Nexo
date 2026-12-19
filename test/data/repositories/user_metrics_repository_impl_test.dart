import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/user_metrics_repository_impl.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/item_interaction.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

void main() {
  late AppDatabase db;
  late UserMetricsRepositoryImpl repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    repo = UserMetricsRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedSong(int id, {bool isMissing = false}) async {
    await db.into(db.songs).insert(
          SongsCompanion.insert(
            id: Value(id),
            title: 'Song $id',
            trackArtistId: 'Artist $id',
            durationMs: 180000,
            filePath: '/music/song_$id.mp3',
            format: AudioFormat.mp3,
            fileSizeBytes: 1024,
            genreNames: const ['Test'],
            dateAddedUtcMs: 0,
            isMissing: Value(isMissing),
          ),
        );
  }

  Future<void> seedPlay(int songId, int timestampMs) async {
    await db.into(db.playbackHistory).insert(
          PlaybackHistoryCompanion.insert(
            songId: songId,
            timestampUtcMs: timestampMs,
          ),
        );
  }

  group('UserMetricsRepositoryImpl', () {
    test('getRecentlyPlayed preserves most-recent-first order (not id order)',
        () async {
      await seedSong(1);
      await seedSong(2);
      await seedSong(3);

      await seedPlay(2, 100);
      await seedPlay(1, 200);
      await seedPlay(3, 300);
      await seedPlay(2, 400); // Song 2 played again most recently

      final result = await repo.getRecentlyPlayed();

      expect(result.isOk, isTrue);
      expect(
        result.valueOrNull!.map((s) => s.id.value).toList(),
        [2, 3, 1],
      );
    });

    test('getTopTracks preserves play-count ranking (not id order)', () async {
      await seedSong(1);
      await seedSong(2);
      await seedSong(3);

      // Song 2: 4 plays, Song 3: 2 plays, Song 1: 1 play
      await seedPlay(1, 10);
      await seedPlay(3, 20);
      await seedPlay(3, 30);
      await seedPlay(2, 40);
      await seedPlay(2, 50);
      await seedPlay(2, 60);
      await seedPlay(2, 70);

      final result = await repo.getTopTracks();

      expect(result.isOk, isTrue);
      expect(
        result.valueOrNull!.map((s) => s.id.value).toList(),
        [2, 3, 1],
      );
    });

    test('setInteraction and getInteraction round-trip and toggle null',
        () async {
      await repo.setInteraction(
        itemId: '1',
        itemType: ItemType.song,
        interaction: InteractionType.like,
      );
      expect(
        (await repo.getInteraction(itemId: '1', itemType: ItemType.song))
            .valueOrNull,
        InteractionType.like,
      );

      await repo.setInteraction(
        itemId: '1',
        itemType: ItemType.song,
        interaction: InteractionType.dislike,
      );
      expect(
        (await repo.getInteraction(itemId: '1', itemType: ItemType.song))
            .valueOrNull,
        InteractionType.dislike,
      );

      await repo.setInteraction(
        itemId: '1',
        itemType: ItemType.song,
        interaction: null,
      );
      expect(
        (await repo.getInteraction(itemId: '1', itemType: ItemType.song))
            .valueOrNull,
        isNull,
      );
    });

    test('getDailyMix excludes missing songs even if liked', () async {
      await seedSong(1, isMissing: false);
      await seedSong(2, isMissing: true);

      await repo.setInteraction(
        itemId: '1',
        itemType: ItemType.song,
        interaction: InteractionType.like,
      );
      await repo.setInteraction(
        itemId: '2',
        itemType: ItemType.song,
        interaction: InteractionType.like,
      );

      final result = await repo.getDailyMix();
      expect(result.isOk, isTrue);
      expect(result.valueOrNull!.map((s) => s.id.value).toList(), [1]);
    });

    test('logSongPlay inserts a timestamped history row', () async {
      await seedSong(1);
      final res = await repo.logSongPlay(const SongId(1));
      expect(res.isOk, isTrue);

      final recent = await repo.getRecentlyPlayed();
      expect(recent.valueOrNull!.map((s) => s.id.value).toList(), [1]);
    });

    test('returns Err(UnexpectedFailure) when database is closed', () async {
      await db.close();

      final result = await repo.getRecentlyPlayed();
      expect(result.isErr, isTrue);
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });
  });
}

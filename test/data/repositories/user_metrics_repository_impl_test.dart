import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/user_metrics_repository_impl.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/item_interaction.dart';
import 'package:nexo/domain/entities/listening_stats.dart';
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

  Future<void> seedSong(
    int id, {
    String? title,
    String? artist,
    String? albumArtist,
    String? album,
    int durationMs = 180000,
    String? coverArtPath,
    bool isMissing = false,
  }) async {
    await db.into(db.songs).insert(
          SongsCompanion.insert(
            id: Value(id),
            title: title ?? 'Song $id',
            trackArtistId: artist ?? 'Artist $id',
            albumArtistId: Value(albumArtist),
            albumId: Value(album),
            durationMs: durationMs,
            filePath: '/music/song_$id.mp3',
            format: AudioFormat.mp3,
            fileSizeBytes: 1024,
            genreNames: const ['Test'],
            coverArtPath: Value(coverArtPath),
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

  int localMs(int year, int month, int day, [int hour = 12, int minute = 0]) {
    return DateTime(year, month, day, hour, minute)
        .toUtc()
        .millisecondsSinceEpoch;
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

    test(
        'getDailyMix filters is_missing = 0 inside likedQuery so missing '
        'likes do not consume the likedLimit quota', () async {
      await seedSong(1, isMissing: true);
      await seedSong(2, isMissing: false);
      await seedSong(3, isMissing: false);

      // Insert the missing liked song first so an unfiltered LIMIT 1 would
      // pick id=1 and drop id=2 completely.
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
      // Seed one play for song 3 so the random fallback branch never runs.
      await seedPlay(3, 100);

      final result = await repo.getDailyMix(
        likedLimit: 1,
        topLimit: 1,
        maxTotal: 5,
      );
      expect(result.isOk, isTrue);
      expect(
        result.valueOrNull!.map((s) => s.id.value).toSet(),
        const {2, 3},
      );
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

  group('Offline Listening Statistics & Rewind', () {
    test('getListeningSummary returns empty summary on empty history',
        () async {
      final result = await repo.getListeningSummary(
        const StatsPeriod.sevenDays(),
        now: DateTime(2026, 6, 15, 14),
      );

      expect(result.isOk, isTrue);
      final summary = result.valueOrNull!;
      expect(summary.isEmpty, isTrue);
      expect(summary.totalPlays, 0);
      expect(summary.totalDuration, Duration.zero);
      expect(summary.changePercent, isNull);
      expect(summary.longestStreakDays, 0);
      expect(summary.peakDay, isNull);
    });

    test(
        'getListeningSummary aggregates totals, splits collaborations without '
        'duplicating global totals, excludes missing songs, and computes streak',
        () async {
      await seedSong(
        1,
        artist: 'Artist A feat. Artist B',
        albumArtist: 'Artist A',
        album: 'Album Alpha',
        durationMs: 120000, // 2m
        coverArtPath: '/covers/a.jpg',
      );
      await seedSong(
        2,
        artist: 'Artist B',
        album: 'Album Beta',
        durationMs: 240000, // 4m
        coverArtPath: '/covers/b.jpg',
      );
      await seedSong(
        3,
        artist: 'Missing Artist',
        album: 'Gone Album',
        durationMs: 300000,
        isMissing: true,
      );

      final now = DateTime(2026, 6, 15, 18);

      // Previous 7-day window (June 2..June 8): 1 play of song 1 = 2m
      await seedPlay(1, localMs(2026, 6, 5));

      // Current 7-day window (June 9..June 15):
      // June 12: song 1 (2m)
      // June 13: song 2 (4m) -> 2-day streak ends
      // June 15: song 1 twice (4m) + missing song 3 (excluded!) -> peak day!
      await seedPlay(1, localMs(2026, 6, 12));
      await seedPlay(2, localMs(2026, 6, 13));
      await seedPlay(1, localMs(2026, 6, 15, 10));
      await seedPlay(1, localMs(2026, 6, 15, 11));
      await seedPlay(3, localMs(2026, 6, 15, 12));

      final result = await repo.getListeningSummary(
        const StatsPeriod.sevenDays(),
        now: now,
      );

      expect(result.isOk, isTrue);
      final summary = result.valueOrNull!;

      // Global totals: 3 plays of song 1 (6m) + 1 play of song 2 (4m) = 10m
      expect(summary.totalPlays, 4);
      expect(summary.totalDuration, const Duration(minutes: 10));
      expect(summary.uniqueSongsCount, 2);
      expect(summary.uniqueArtistsCount, 2);
      expect(summary.uniqueAlbumsCount, 2);
      expect(summary.activeDaysCount, 3);
      expect(summary.windowDaysCount, 7);

      // Previous window had 2m vs 10m now => +400%
      expect(summary.changePercent, 400);

      // Streak: June 12 + June 13 = 2 days
      expect(summary.longestStreakDays, 2);

      // Peak day: June 15 (4m)
      expect(summary.peakDay?.date, DateTime(2026, 6, 15));
      expect(summary.peakDay?.totalDuration, const Duration(minutes: 4));

      // Artist B credited on song 1 (6m) + song 2 (4m) = 10m; Artist A = 6m
      expect(summary.topArtists.map((a) => a.name).toList(), [
        'Artist B',
        'Artist A',
      ]);
      expect(
          summary.topArtists.first.totalDuration, const Duration(minutes: 10));
      expect(summary.topArtists.first.uniqueTrackCount, 2);
      expect(summary.topArtists.last.totalDuration, const Duration(minutes: 6));

      // Top song #1 is song 1 (6m, 3 plays)
      expect(summary.topSongs.first.song.id.value, 1);
      expect(summary.topSongs.first.playCount, 3);
      expect(summary.topSongs.first.totalDuration, const Duration(minutes: 6));

      // Top album #1 is Album Alpha (6m)
      expect(summary.topAlbums.first.albumName, 'Album Alpha');
      expect(summary.topAlbums.first.totalDuration, const Duration(minutes: 6));
    });

    test('getPlaybackHistory paginates newest-first and excludes missing songs',
        () async {
      await seedSong(1);
      await seedSong(2);
      await seedSong(3, isMissing: true);

      await seedPlay(1, localMs(2026, 6, 10, 9));
      await seedPlay(2, localMs(2026, 6, 10, 10));
      await seedPlay(3, localMs(2026, 6, 10, 11)); // missing -> excluded
      await seedPlay(1, localMs(2026, 6, 10, 12));

      final page1Res = await repo.getPlaybackHistory(limit: 2, offset: 0);
      expect(page1Res.isOk, isTrue);
      final page1 = page1Res.valueOrNull!;
      expect(page1.totalCount, 3);
      expect(page1.hasMore, isTrue);
      expect(page1.entries.map((e) => e.song.id.value).toList(), [1, 2]);

      final page2Res = await repo.getPlaybackHistory(limit: 2, offset: 2);
      expect(page2Res.isOk, isTrue);
      final page2 = page2Res.valueOrNull!;
      expect(page2.totalCount, 3);
      expect(page2.hasMore, isFalse);
      expect(page2.entries.map((e) => e.song.id.value).toList(), [1]);
    });

    test(
        'getAvailableRewindPeriods respects 1-minute floor and '
        'getListeningRewind computes discoveries, single-day replay, and year details',
        () async {
      await seedSong(
        1,
        artist: 'Veteran',
        album: 'Old Album',
        durationMs: 120000,
        coverArtPath: '/covers/vet.jpg',
      );
      await seedSong(
        2,
        artist: 'Newcomer & Veteran',
        album: 'Collab Album',
        durationMs: 180000,
        coverArtPath: '/covers/new.jpg',
      );
      await seedSong(
        3,
        artist: 'ShortTrack',
        durationMs: 20000, // 20s
      );

      final now = DateTime(2026, 6, 15, 18);

      // Before 2026: only Veteran was played (so Veteran is NOT new,
      // Newcomer IS discovered in 2026!).
      await seedPlay(1, localMs(2025, 12, 20));

      // Inside 2026:
      // Jan 2: song 1 (first play of the year!)
      await seedPlay(1, localMs(2026, 1, 2, 8));
      // Feb 10: song 2 (credits both Newcomer and Veteran)
      await seedPlay(2, localMs(2026, 2, 10, 14));
      // June 10..11: song 1 (Veteran)
      await seedPlay(1, localMs(2026, 6, 10, 10));
      await seedPlay(1, localMs(2026, 6, 11, 10));
      // Single-day obsession on June 12: song 2 played 3 times!
      await seedPlay(2, localMs(2026, 6, 12, 10));
      await seedPlay(2, localMs(2026, 6, 12, 11));
      await seedPlay(2, localMs(2026, 6, 12, 12));

      final periodsRes = await repo.getAvailableRewindPeriods(now: now);
      expect(periodsRes.isOk, isTrue);
      expect(periodsRes.valueOrNull, ListeningRewindPeriod.values);

      final rewindRes = await repo.getListeningRewind(
        ListeningRewindPeriod.year,
        now: now,
      );
      expect(rewindRes.isOk, isTrue);
      final rewind = rewindRes.valueOrNull!;

      expect(rewind.isEmpty, isFalse);
      // Only Newcomer is newly discovered (Veteran already had 2025 history).
      expect(
        rewind.discoveredArtists.map((a) => a.name).toList(),
        ['Newcomer'],
      );

      // Single-day replay highlight: song 2 with 3 plays on June 12.
      expect(rewind.replay, isNotNull);
      expect(rewind.replay!.song.id.value, 2);
      expect(rewind.replay!.plays, 3);
      expect(rewind.replay!.day, DateTime(2026, 6, 12));

      // Year details: first play is Jan 2 song 1; loyal artist is Veteran
      // across 5 distinct days (Jan 2, Feb 10, Jun 10, Jun 11, Jun 12).
      final yearDetails = rewind.yearDetails!;
      expect(yearDetails.firstPlay?.song.id.value, 1);
      expect(yearDetails.loyalArtist?.name, 'Veteran');
      expect(yearDetails.loyalArtistDays, 5);
      expect(yearDetails.monthlyTopArtists[1]?.name, 'Veteran');
      expect(yearDetails.monthlyTopArtists[2]?.name, 'Newcomer');

      expect(
        rewind.coverArtPaths,
        containsAll(['/covers/new.jpg', '/covers/vet.jpg']),
      );
    });

    test('getAvailableRewindPeriods returns empty when total listening < 60s',
        () async {
      await seedSong(1, durationMs: 25000); // 25s
      final now = DateTime(2026, 6, 15, 18);
      await seedPlay(1, localMs(2026, 6, 15, 10));

      final periodsRes = await repo.getAvailableRewindPeriods(now: now);
      expect(periodsRes.isOk, isTrue);
      expect(periodsRes.valueOrNull, isEmpty);
    });

    test('getAvailableStatsYears returns distinct years newest-first',
        () async {
      await seedSong(1);
      await seedSong(2, isMissing: true);

      await seedPlay(1, localMs(2024, 5, 1));
      await seedPlay(1, localMs(2026, 3, 1));
      await seedPlay(2, localMs(2025, 4, 1)); // missing song excluded

      final yearsRes = await repo.getAvailableStatsYears();
      expect(yearsRes.isOk, isTrue);
      expect(yearsRes.valueOrNull, [2026, 2024]);
    });
  });
}

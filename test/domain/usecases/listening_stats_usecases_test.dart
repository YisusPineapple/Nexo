import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/item_interaction.dart';
import 'package:nexo/domain/entities/listening_stats.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/repositories/user_metrics_repository.dart';
import 'package:nexo/domain/usecases/listening_stats_usecases.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

class _FakeUserMetricsRepository implements UserMetricsRepository {
  ListeningSummary? summaryToReturn;
  PlaybackHistoryPage? historyPageToReturn;
  ListeningRewind? rewindToReturn;
  List<ListeningRewindPeriod> periodsToReturn = const [];
  List<int> yearsToReturn = const [];
  List<Song> recentToReturn = const [];
  List<Song> topToReturn = const [];
  List<Song> mixToReturn = const [];

  @override
  Future<Result<ListeningSummary, Failure>> getListeningSummary(
    StatsPeriod period, {
    DateTime? now,
  }) async {
    return Ok(
      summaryToReturn ??
          ListeningSummary(
            window: ListeningDateWindow.forStatsPeriod(
              period,
              now ?? DateTime(2026, 6, 15),
            ),
            totalDuration: Duration.zero,
            totalPlays: 0,
            uniqueSongsCount: 0,
            uniqueArtistsCount: 0,
            uniqueAlbumsCount: 0,
            activeDaysCount: 0,
            windowDaysCount: 0,
          ),
    );
  }

  @override
  Future<Result<PlaybackHistoryPage, Failure>> getPlaybackHistory({
    StatsPeriod? period,
    int limit = 50,
    int offset = 0,
    DateTime? now,
  }) async {
    return Ok(
      historyPageToReturn ??
          PlaybackHistoryPage(
            entries: const [],
            totalCount: 0,
            offset: offset,
            limit: limit,
          ),
    );
  }

  @override
  Future<Result<ListeningRewind, Failure>> getListeningRewind(
    ListeningRewindPeriod period, {
    DateTime? now,
  }) async {
    return Ok(
      rewindToReturn ??
          ListeningRewind(
            period: period,
            summary: ListeningSummary(
              window: ListeningDateWindow.forRewindPeriod(
                period,
                now ?? DateTime(2026, 6, 15),
              ),
              totalDuration: Duration.zero,
              totalPlays: 0,
              uniqueSongsCount: 0,
              uniqueArtistsCount: 0,
              uniqueAlbumsCount: 0,
              activeDaysCount: 0,
              windowDaysCount: 0,
            ),
          ),
    );
  }

  @override
  Future<Result<List<ListeningRewindPeriod>, Failure>>
      getAvailableRewindPeriods({DateTime? now}) async {
    return Ok(periodsToReturn);
  }

  @override
  Future<Result<List<int>, Failure>> getAvailableStatsYears() async {
    return Ok(yearsToReturn);
  }

  @override
  Future<Result<List<Song>, Failure>> getRecentlyPlayed(
      {int limit = 50}) async {
    return Ok(recentToReturn);
  }

  @override
  Future<Result<List<Song>, Failure>> getTopTracks({int limit = 20}) async {
    return Ok(topToReturn);
  }

  @override
  Future<Result<List<Song>, Failure>> getDailyMix({
    int likedLimit = 20,
    int topLimit = 30,
    int maxTotal = 50,
  }) async {
    return Ok(mixToReturn);
  }

  @override
  Future<Result<InteractionType?, Failure>> getInteraction({
    required String itemId,
    required ItemType itemType,
  }) async {
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> logSongPlay(SongId songId) async {
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> setInteraction({
    required String itemId,
    required ItemType itemType,
    required InteractionType? interaction,
  }) async {
    return const Ok(null);
  }
}

Song _makeSong(int id) {
  return Song.create(
    id: SongId(id),
    title: 'Track $id',
    trackArtistId: ArtistId('Artist $id'),
    duration: const Duration(minutes: 3),
    filePath: '/music/$id.mp3',
    format: AudioFormat.mp3,
    fileSizeBytes: 1000,
    dateAddedUtc: DateTime.utc(2026),
  ).valueOrNull!;
}

void main() {
  group('ListeningDateWindow', () {
    test('year window compares against exact YTD slice of previous year', () {
      final now = DateTime(2026, 6, 15, 16, 30);
      final window = ListeningDateWindow.forStatsPeriod(
        const StatsPeriod.year(2026),
        now,
      );

      expect(window.start, DateTime(2026, 1, 1));
      expect(window.end, DateTime(2026, 6, 16));
      expect(window.previousStart, DateTime(2025, 1, 1));
      expect(window.previousEnd, DateTime(2025, 6, 16));
    });

    test('past year window covers full Jan 1..Jan 1 span', () {
      final now = DateTime(2026, 6, 15);
      final window = ListeningDateWindow.forStatsPeriod(
        const StatsPeriod.year(2024),
        now,
      );

      expect(window.start, DateTime(2024, 1, 1));
      expect(window.end, DateTime(2025, 1, 1));
      expect(window.previousStart, DateTime(2023, 1, 1));
      expect(window.previousEnd, DateTime(2024, 1, 1));
    });
  });

  group('ListeningSummary metrics', () {
    test('computes ratios, streak, peakDay and favoriteWeekday accurately', () {
      final song1 = _makeSong(1);
      final song2 = _makeSong(2);

      final summary = ListeningSummary(
        window: ListeningDateWindow.forStatsPeriod(
          const StatsPeriod.sevenDays(),
          DateTime(2026, 6, 15),
        ),
        totalDuration: const Duration(minutes: 20),
        totalPlays: 5,
        uniqueSongsCount: 2,
        uniqueArtistsCount: 2,
        uniqueAlbumsCount: 1,
        activeDaysCount: 3,
        windowDaysCount: 7,
        previousDuration: const Duration(minutes: 10),
        dailyActivity: [
          DailyListeningBucket(
            date: DateTime(2026, 6, 10), // Wednesday
            playCount: 1,
            totalDuration: const Duration(minutes: 3),
          ),
          DailyListeningBucket(
            date: DateTime(2026, 6, 11), // Thursday
            playCount: 3,
            totalDuration: const Duration(minutes: 12),
          ),
          DailyListeningBucket(
            date: DateTime(2026, 6, 15), // Monday
            playCount: 1,
            totalDuration: const Duration(minutes: 5),
          ),
        ],
        weekdayTotals: const {
          DateTime.monday: Duration(minutes: 5),
          DateTime.wednesday: Duration(minutes: 3),
          DateTime.thursday: Duration(minutes: 12),
        },
        topSongs: [
          SongListeningStat(
            song: song1,
            playCount: 4,
            totalDuration: const Duration(minutes: 15),
          ),
          SongListeningStat(
            song: song2,
            playCount: 1,
            totalDuration: const Duration(minutes: 5),
          ),
        ],
        topArtists: const [
          ArtistListeningStat(
            name: 'Artist 1',
            playCount: 4,
            totalDuration: Duration(minutes: 15),
            uniqueTrackCount: 1,
          ),
        ],
      );

      expect(summary.changePercent, 100);
      expect(summary.activeDaySharePercent, 43);
      expect(summary.topArtistSharePercent, 75.0);
      expect(summary.topFiveSongsSharePercent, 100.0);
      expect(summary.longestStreakDays, 2);
      expect(summary.peakDay?.date, DateTime(2026, 6, 11));
      expect(summary.favoriteWeekday, DateTime.thursday);
    });
  });

  group('ListeningStats UseCases', () {
    late _FakeUserMetricsRepository fakeRepo;

    setUp(() {
      fakeRepo = _FakeUserMetricsRepository();
    });

    test('GetPlaybackHistoryUseCase validates limit and offset', () async {
      final useCase = GetPlaybackHistoryUseCase(fakeRepo);

      final badLimit = await useCase.call(
        (period: null, limit: 0, offset: 0, now: null),
      );
      expect(badLimit.isErr, isTrue);

      final badOffset = await useCase.call(
        (period: null, limit: 20, offset: -1, now: null),
      );
      expect(badOffset.isErr, isTrue);

      final ok = await useCase.call(
        (period: null, limit: 20, offset: 0, now: null),
      );
      expect(ok.isOk, isTrue);
    });

    test('GetForYouFeedUseCase combines feeds and topTrackStats', () async {
      final s1 = _makeSong(1);
      fakeRepo.recentToReturn = [s1];
      fakeRepo.topToReturn = [s1];
      fakeRepo.mixToReturn = [s1];
      fakeRepo.summaryToReturn = ListeningSummary(
        window: ListeningDateWindow.forStatsPeriod(
          const StatsPeriod.allTime(),
          DateTime(2026, 6, 15),
        ),
        totalDuration: const Duration(minutes: 6),
        totalPlays: 2,
        uniqueSongsCount: 1,
        uniqueArtistsCount: 1,
        uniqueAlbumsCount: 1,
        activeDaysCount: 1,
        windowDaysCount: 1,
        topSongs: [
          SongListeningStat(
            song: s1,
            playCount: 2,
            totalDuration: const Duration(minutes: 6),
          ),
        ],
      );

      final useCase = GetForYouFeedUseCase(fakeRepo);
      final res = await useCase.call(DateTime(2026, 6, 15));

      expect(res.isOk, isTrue);
      final feed = res.valueOrNull!;
      expect(feed.recentlyPlayed, [s1]);
      expect(feed.topTrackStats.single.playCount, 2);
    });
  });
}

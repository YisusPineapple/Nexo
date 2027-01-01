import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/item_interaction.dart';
import 'package:nexo/domain/entities/listening_stats.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/repositories/user_metrics_repository.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:nexo/presentation/providers/for_you_provider.dart';
import 'package:nexo/presentation/providers/listening_stats_providers.dart';
import 'package:nexo/presentation/providers/repository_providers.dart';

class _FakeMetricsRepository implements UserMetricsRepository {
  final List<PlaybackHistoryEntry> entries = [];
  bool failNextHistoryCall = false;

  @override
  Future<Result<PlaybackHistoryPage, Failure>> getPlaybackHistory({
    StatsPeriod? period,
    int limit = 50,
    int offset = 0,
    DateTime? now,
  }) async {
    if (failNextHistoryCall) {
      failNextHistoryCall = false;
      return const Err(UnexpectedFailure('DB error'));
    }
    final slice = entries.skip(offset).take(limit).toList();
    return Ok(
      PlaybackHistoryPage(
        entries: slice,
        totalCount: entries.length,
        offset: offset,
        limit: limit,
      ),
    );
  }

  @override
  Future<Result<ListeningSummary, Failure>> getListeningSummary(
    StatsPeriod period, {
    DateTime? now,
  }) async {
    return Ok(
      ListeningSummary(
        window: ListeningDateWindow.forStatsPeriod(
          period,
          now ?? DateTime(2026, 6, 15),
        ),
        totalDuration: const Duration(minutes: 12),
        totalPlays: 4,
        uniqueSongsCount: 1,
        uniqueArtistsCount: 1,
        uniqueAlbumsCount: 1,
        activeDaysCount: 1,
        windowDaysCount: 7,
      ),
    );
  }

  @override
  Future<Result<ListeningRewind, Failure>> getListeningRewind(
    ListeningRewindPeriod period, {
    DateTime? now,
  }) async {
    return Ok(
      ListeningRewind(
        period: period,
        summary: (await getListeningSummary(
          const StatsPeriod.allTime(),
          now: now,
        ))
            .valueOrNull!,
      ),
    );
  }

  @override
  Future<Result<List<ListeningRewindPeriod>, Failure>>
      getAvailableRewindPeriods({DateTime? now}) async {
    return const Ok([ListeningRewindPeriod.weeks]);
  }

  @override
  Future<Result<List<int>, Failure>> getAvailableStatsYears() async {
    return const Ok([2026]);
  }

  @override
  Future<Result<List<Song>, Failure>> getRecentlyPlayed(
      {int limit = 50}) async {
    return Ok(entries.isEmpty ? const [] : [entries.first.song]);
  }

  @override
  Future<Result<List<Song>, Failure>> getTopTracks({int limit = 20}) async {
    return Ok(entries.isEmpty ? const [] : [entries.first.song]);
  }

  @override
  Future<Result<List<Song>, Failure>> getDailyMix({
    int likedLimit = 20,
    int topLimit = 30,
    int maxTotal = 50,
  }) async {
    return Ok(entries.isEmpty ? const [] : [entries.first.song]);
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

Song _song(int id) {
  return Song.create(
    id: SongId(id),
    title: 'Song $id',
    trackArtistId: ArtistId('Artist $id'),
    duration: const Duration(minutes: 3),
    filePath: '/music/$id.mp3',
    format: AudioFormat.mp3,
    fileSizeBytes: 1000,
    dateAddedUtc: DateTime.utc(2026),
  ).valueOrNull!;
}

void main() {
  group('ListeningStats Providers', () {
    late _FakeMetricsRepository fakeRepo;
    late ProviderContainer container;

    setUp(() {
      fakeRepo = _FakeMetricsRepository();
      container = ProviderContainer(
        overrides: [
          userMetricsRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('playbackHistoryProvider paginates and handles loadMore failure',
        () async {
      final song = _song(1);
      for (var i = 0; i < 65; i++) {
        fakeRepo.entries.add(
          PlaybackHistoryEntry(
            historyId: 100 - i,
            song: song,
            playedAtUtc: DateTime.utc(2026, 6, 15, 12, 0).subtract(
              Duration(minutes: i),
            ),
          ),
        );
      }

      const period = StatsPeriod.sevenDays();
      final sub = container.listen(
        playbackHistoryProvider(period),
        (_, __) {},
      );
      addTearDown(sub.close);

      final page1 =
          await container.read(playbackHistoryProvider(period).future);
      expect(page1.entries.length, 50);
      expect(page1.totalCount, 65);
      expect(page1.hasMore, isTrue);

      fakeRepo.failNextHistoryCall = true;
      await container.read(playbackHistoryProvider(period).notifier).loadMore();

      final afterErr = container.read(playbackHistoryProvider(period)).value!;
      expect(afterErr.entries.length, 50);
      expect(afterErr.loadMoreError, 'DB error');
      expect(afterErr.isLoadingMore, isFalse);

      await container.read(playbackHistoryProvider(period).notifier).loadMore();

      final page2 = container.read(playbackHistoryProvider(period)).value!;
      expect(page2.entries.length, 65);
      expect(page2.hasMore, isFalse);
      expect(page2.loadMoreError, isNull);
    });

    test('listeningSummaryProvider and availableRewindPeriodsProvider resolve',
        () async {
      final summary = await container.read(
        listeningSummaryProvider(const StatsPeriod.sevenDays()).future,
      );
      final periods = await container.read(
        availableRewindPeriodsProvider.future,
      );

      expect(summary.totalPlays, 4);
      expect(periods, [ListeningRewindPeriod.weeks]);
    });

    test('forYouControllerProvider loads via GetForYouFeedUseCase', () async {
      fakeRepo.entries.add(
        PlaybackHistoryEntry(
          historyId: 1,
          song: _song(7),
          playedAtUtc: DateTime.utc(2026, 6, 15),
        ),
      );

      final data = await container.read(forYouControllerProvider.future);
      expect(data.recentlyPlayed.single.id.value, 7);
    });
  });
}

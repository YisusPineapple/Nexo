import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/listening_stats.dart';
import '../../domain/entities/playlist.dart';
import '../../domain/entities/song.dart';
import '../../domain/usecases/listening_stats_usecases.dart';
import 'playlist_providers.dart';
import 'repository_providers.dart';

// --- UseCase Providers ---

final getListeningSummaryUseCaseProvider =
    Provider<GetListeningSummaryUseCase>((ref) {
  return GetListeningSummaryUseCase(ref.watch(userMetricsRepositoryProvider));
});

final getPlaybackHistoryUseCaseProvider =
    Provider<GetPlaybackHistoryUseCase>((ref) {
  return GetPlaybackHistoryUseCase(ref.watch(userMetricsRepositoryProvider));
});

final getListeningRewindUseCaseProvider =
    Provider<GetListeningRewindUseCase>((ref) {
  return GetListeningRewindUseCase(ref.watch(userMetricsRepositoryProvider));
});

final getAvailableRewindPeriodsUseCaseProvider =
    Provider<GetAvailableRewindPeriodsUseCase>((ref) {
  return GetAvailableRewindPeriodsUseCase(
    ref.watch(userMetricsRepositoryProvider),
  );
});

final getAvailableStatsYearsUseCaseProvider =
    Provider<GetAvailableStatsYearsUseCase>((ref) {
  return GetAvailableStatsYearsUseCase(
    ref.watch(userMetricsRepositoryProvider),
  );
});

final getForYouFeedUseCaseProvider = Provider<GetForYouFeedUseCase>((ref) {
  return GetForYouFeedUseCase(ref.watch(userMetricsRepositoryProvider));
});

final saveTracksAsPlaylistUseCaseProvider =
    Provider<SaveTracksAsPlaylistUseCase>((ref) {
  return SaveTracksAsPlaylistUseCase(ref.watch(playlistRepositoryProvider));
});

// --- Statistics & Rewind Providers ---

final listeningSummaryProvider = FutureProvider.autoDispose
    .family<ListeningSummary, StatsPeriod>((ref, period) async {
  final useCase = ref.watch(getListeningSummaryUseCaseProvider);
  final result = await useCase.call((period: period, now: null));
  return result.when(ok: (summary) => summary, err: (e) => throw e);
});

final availableStatsYearsProvider =
    FutureProvider.autoDispose<List<int>>((ref) async {
  final useCase = ref.watch(getAvailableStatsYearsUseCaseProvider);
  final result = await useCase.call(null);
  return result.when(ok: (years) => years, err: (e) => throw e);
});

final listeningRewindProvider = FutureProvider.autoDispose
    .family<ListeningRewind, ListeningRewindPeriod>((ref, period) async {
  final useCase = ref.watch(getListeningRewindUseCaseProvider);
  final result = await useCase.call((period: period, now: null));
  return result.when(ok: (rewind) => rewind, err: (e) => throw e);
});

final availableRewindPeriodsProvider =
    FutureProvider.autoDispose<List<ListeningRewindPeriod>>((ref) async {
  final useCase = ref.watch(getAvailableRewindPeriodsUseCaseProvider);
  final result = await useCase.call(null);
  return result.when(ok: (periods) => periods, err: (e) => throw e);
});

// --- Paginated History State & Notifier ---

final class PlaybackHistoryState {
  const PlaybackHistoryState({
    required this.entries,
    required this.totalCount,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<PlaybackHistoryEntry> entries;
  final int totalCount;
  final bool hasMore;
  final bool isLoadingMore;
  final String? loadMoreError;

  PlaybackHistoryState copyWith({
    List<PlaybackHistoryEntry>? entries,
    int? totalCount,
    bool? hasMore,
    bool? isLoadingMore,
    String? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return PlaybackHistoryState(
      entries: entries ?? this.entries,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
    );
  }
}

class PlaybackHistoryNotifier
    extends AutoDisposeFamilyAsyncNotifier<PlaybackHistoryState, StatsPeriod?> {
  static const int _pageSize = 50;

  @override
  Future<PlaybackHistoryState> build(StatsPeriod? arg) async {
    final useCase = ref.watch(getPlaybackHistoryUseCaseProvider);
    final result = await useCase.call(
      (period: arg, limit: _pageSize, offset: 0, now: null),
    );
    final page = result.when(ok: (p) => p, err: (e) => throw e);
    return PlaybackHistoryState(
      entries: page.entries,
      totalCount: page.totalCount,
      hasMore: page.hasMore,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.isLoadingMore || !current.hasMore) {
      return;
    }

    state = AsyncData(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final useCase = ref.read(getPlaybackHistoryUseCaseProvider);
    final result = await useCase.call((
      period: arg,
      limit: _pageSize,
      offset: current.entries.length,
      now: null,
    ));

    result.when(
      ok: (page) {
        state = AsyncData(
          PlaybackHistoryState(
            entries: [...current.entries, ...page.entries],
            totalCount: page.totalCount,
            hasMore: page.hasMore,
          ),
        );
      },
      err: (failure) {
        state = AsyncData(
          current.copyWith(
            isLoadingMore: false,
            loadMoreError: failure.message,
          ),
        );
      },
    );
  }
}

final playbackHistoryProvider = AsyncNotifierProvider.autoDispose
    .family<PlaybackHistoryNotifier, PlaybackHistoryState, StatsPeriod?>(
  PlaybackHistoryNotifier.new,
);

// --- Playlist Save Helper ---

final statsActionsControllerProvider = Provider<StatsActionsController>((ref) {
  return StatsActionsController(ref);
});

class StatsActionsController {
  StatsActionsController(this._ref);

  final Ref _ref;

  Future<({Playlist? playlist, String? error})> saveTracksAsPlaylist({
    required String name,
    required List<Song> songs,
  }) async {
    final useCase = _ref.read(saveTracksAsPlaylistUseCaseProvider);
    final result = await useCase.call((name: name, songs: songs));
    return result.when(
      ok: (playlist) {
        _ref.invalidate(playlistsProvider);
        return (playlist: playlist, error: null);
      },
      err: (failure) => (playlist: null, error: failure.message),
    );
  }
}

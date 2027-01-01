import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/listening_stats.dart';
import '../entities/playlist.dart';
import '../entities/song.dart';
import '../repositories/playlist_repository.dart';
import '../repositories/user_metrics_repository.dart';
import '../value_objects/playlist_id.dart';
import '../value_objects/song_id.dart';
import 'use_case.dart';

typedef GetListeningSummaryParams = ({StatsPeriod period, DateTime? now});

final class GetListeningSummaryUseCase
    implements UseCase<ListeningSummary, GetListeningSummaryParams> {
  GetListeningSummaryUseCase(this._repository);

  final UserMetricsRepository _repository;

  @override
  Future<Result<ListeningSummary, Failure>> call(
    GetListeningSummaryParams params,
  ) {
    return _repository.getListeningSummary(params.period, now: params.now);
  }
}

typedef GetPlaybackHistoryParams = ({
  StatsPeriod? period,
  int limit,
  int offset,
  DateTime? now,
});

final class GetPlaybackHistoryUseCase
    implements UseCase<PlaybackHistoryPage, GetPlaybackHistoryParams> {
  GetPlaybackHistoryUseCase(this._repository);

  final UserMetricsRepository _repository;

  @override
  Future<Result<PlaybackHistoryPage, Failure>> call(
    GetPlaybackHistoryParams params,
  ) {
    if (params.limit <= 0 || params.offset < 0) {
      return Future.value(
        const Err(
          ValidationFailure(
            'History pagination requires positive limit and non-negative offset.',
          ),
        ),
      );
    }
    return _repository.getPlaybackHistory(
      period: params.period,
      limit: params.limit,
      offset: params.offset,
      now: params.now,
    );
  }
}

typedef GetListeningRewindParams = ({
  ListeningRewindPeriod period,
  DateTime? now,
});

final class GetListeningRewindUseCase
    implements UseCase<ListeningRewind, GetListeningRewindParams> {
  GetListeningRewindUseCase(this._repository);

  final UserMetricsRepository _repository;

  @override
  Future<Result<ListeningRewind, Failure>> call(
    GetListeningRewindParams params,
  ) {
    return _repository.getListeningRewind(params.period, now: params.now);
  }
}

final class GetAvailableRewindPeriodsUseCase
    implements UseCase<List<ListeningRewindPeriod>, DateTime?> {
  GetAvailableRewindPeriodsUseCase(this._repository);

  final UserMetricsRepository _repository;

  @override
  Future<Result<List<ListeningRewindPeriod>, Failure>> call(DateTime? now) {
    return _repository.getAvailableRewindPeriods(now: now);
  }
}

final class GetAvailableStatsYearsUseCase implements UseCase<List<int>, void> {
  GetAvailableStatsYearsUseCase(this._repository);

  final UserMetricsRepository _repository;

  @override
  Future<Result<List<int>, Failure>> call(void params) {
    return _repository.getAvailableStatsYears();
  }
}

final class GetForYouFeedUseCase implements UseCase<ForYouFeed, DateTime?> {
  GetForYouFeedUseCase(this._repository);

  final UserMetricsRepository _repository;

  @override
  Future<Result<ForYouFeed, Failure>> call(DateTime? now) async {
    final results = await Future.wait([
      _repository.getRecentlyPlayed(),
      _repository.getTopTracks(),
      _repository.getDailyMix(),
      _repository.getListeningSummary(
        const StatsPeriod.allTime(),
        now: now,
      ),
    ]);

    final recentlyPlayed = results[0].when(
      ok: (v) => v as List<Song>,
      err: (e) => e,
    );
    if (recentlyPlayed is Failure) {
      return Err(recentlyPlayed);
    }

    final topTracks = results[1].when(
      ok: (v) => v as List<Song>,
      err: (e) => e,
    );
    if (topTracks is Failure) {
      return Err(topTracks);
    }

    final dailyMix = results[2].when(
      ok: (v) => v as List<Song>,
      err: (e) => e,
    );
    if (dailyMix is Failure) {
      return Err(dailyMix);
    }

    final summaryResult = results[3];
    final topStats = summaryResult.when(
      ok: (v) => (v as ListeningSummary).topSongs.take(20).toList(),
      err: (_) => const <SongListeningStat>[],
    );

    return Ok(
      ForYouFeed(
        recentlyPlayed: recentlyPlayed as List<Song>,
        topTracks: topTracks as List<Song>,
        dailyMix: dailyMix as List<Song>,
        topTrackStats: topStats,
      ),
    );
  }
}

typedef SaveTracksAsPlaylistParams = ({String name, List<Song> songs});

final class SaveTracksAsPlaylistUseCase
    implements UseCase<Playlist, SaveTracksAsPlaylistParams> {
  SaveTracksAsPlaylistUseCase(this._playlistRepository);

  final PlaylistRepository _playlistRepository;

  @override
  Future<Result<Playlist, Failure>> call(
    SaveTracksAsPlaylistParams params,
  ) async {
    final trimmedName = params.name.trim();
    if (trimmedName.isEmpty) {
      return const Err(ValidationFailure('Playlist name cannot be empty.'));
    }
    if (params.songs.isEmpty) {
      return const Err(
        ValidationFailure('Cannot create a playlist without songs.'),
      );
    }

    final uniqueIds = <SongId>[];
    final seen = <int>{};
    for (final song in params.songs) {
      if (seen.add(song.id.value)) {
        uniqueIds.add(song.id);
      }
    }

    final playlistResult = Playlist.create(
      id: PlaylistId(DateTime.now().millisecondsSinceEpoch.toString()),
      name: trimmedName,
      dateCreated: DateTime.now(),
    );

    final Playlist playlist;
    switch (playlistResult) {
      case Err(error: final e):
        return Err(e);
      case Ok(value: final v):
        playlist = v;
    }

    final saveResult = await _playlistRepository.savePlaylist(playlist);
    if (saveResult.isErr) {
      return Err(
          saveResult.when(ok: (_) => throw StateError(''), err: (e) => e));
    }

    for (final songId in uniqueIds) {
      final addResult = await _playlistRepository.addSongToPlaylist(
        playlist.id,
        songId,
      );
      if (addResult.isErr) {
        return Err(
          addResult.when(ok: (_) => throw StateError(''), err: (e) => e),
        );
      }
    }

    return Ok(playlist);
  }
}

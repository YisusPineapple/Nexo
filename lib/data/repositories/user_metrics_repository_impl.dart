import 'dart:math';

import 'package:drift/drift.dart';

import '../../core/error/failures.dart';
import '../../core/utils/artist_splitter.dart';
import '../../core/utils/crash_logger.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/item_interaction.dart';
import '../../domain/entities/listening_stats.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/user_metrics_repository.dart';
import '../../domain/value_objects/song_id.dart';
import '../local/app_database.dart';
import '../local/mappers/song_mapper.dart';

class UserMetricsRepositoryImpl implements UserMetricsRepository {
  UserMetricsRepositoryImpl(this._db);

  final AppDatabase _db;
  final SongMapper _songMapper = const SongMapper();

  static const int _maxTopSongs = 50;
  static const int _maxTopArtists = 30;
  static const int _maxTopAlbums = 30;
  static const int _maxRewindCovers = 16;

  @override
  Future<Result<void, Failure>> logSongPlay(SongId songId) async {
    try {
      await _db.into(_db.playbackHistory).insert(
            PlaybackHistoryCompanion.insert(
              songId: songId.value,
              timestampUtcMs: DateTime.now().toUtc().millisecondsSinceEpoch,
            ),
          );
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to log song play', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> setInteraction({
    required String itemId,
    required ItemType itemType,
    required InteractionType? interaction,
  }) async {
    try {
      if (interaction == null) {
        await (_db.delete(_db.itemInteractions)
              ..where((t) =>
                  t.itemId.equals(itemId) & t.itemType.equals(itemType.name)))
            .go();
      } else {
        final value = interaction == InteractionType.like ? 1 : -1;
        await _db.into(_db.itemInteractions).insertOnConflictUpdate(
              ItemInteractionsCompanion.insert(
                itemId: itemId,
                itemType: itemType.name,
                interaction: value,
                timestampUtcMs: DateTime.now().toUtc().millisecondsSinceEpoch,
              ),
            );
      }
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to set interaction', cause: e));
    }
  }

  @override
  Future<Result<InteractionType?, Failure>> getInteraction({
    required String itemId,
    required ItemType itemType,
  }) async {
    try {
      final row = await (_db.select(_db.itemInteractions)
            ..where((t) =>
                t.itemId.equals(itemId) & t.itemType.equals(itemType.name)))
          .getSingleOrNull();

      if (row == null) {
        return const Ok(null);
      }
      return Ok(row.interaction == 1
          ? InteractionType.like
          : InteractionType.dislike);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to get interaction', cause: e));
    }
  }

  // --- For You implementations ---

  @override
  Future<Result<List<Song>, Failure>> getRecentlyPlayed(
      {int limit = 50}) async {
    try {
      final songIds = await _getSongIdsFromCustomQuery(
        '''
        SELECT song_id, MAX(timestamp_utc_ms) as last_played
        FROM playback_history
        WHERE song_id IN (SELECT id FROM songs WHERE is_missing = 0)
        GROUP BY song_id
        ORDER BY last_played DESC
        LIMIT ?;
        ''',
        [limit],
      );
      return await _fetchSongsByIds(songIds);
    } catch (e) {
      return Err(
          UnexpectedFailure('Failed to fetch recently played', cause: e));
    }
  }

  @override
  Future<Result<List<Song>, Failure>> getTopTracks({int limit = 20}) async {
    try {
      final songIds = await _getSongIdsFromCustomQuery(
        '''
        SELECT song_id, COUNT(*) as play_count, MAX(timestamp_utc_ms) as last_played
        FROM playback_history
        WHERE song_id IN (SELECT id FROM songs WHERE is_missing = 0)
        GROUP BY song_id
        ORDER BY play_count DESC, last_played DESC
        LIMIT ?;
        ''',
        [limit],
      );
      return await _fetchSongsByIds(songIds);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to fetch top tracks', cause: e));
    }
  }

  @override
  Future<Result<List<Song>, Failure>> getDailyMix({
    int likedLimit = 20,
    int topLimit = 30,
    int maxTotal = 50,
  }) async {
    try {
      // 1. Fetch non-missing Liked Songs so missing tracks do not under-fill
      //    the liked quota. item_id is TEXT (shared across item types), so
      //    restrict to integer strings before casting.
      final likedQuery = _db.customSelect(
        '''
        SELECT ii.item_id
        FROM item_interactions ii
        JOIN songs s ON s.id = CAST(ii.item_id AS INTEGER)
        WHERE ii.item_type = 'song'
          AND ii.interaction = 1
          AND ii.item_id GLOB '[0-9]*'
          AND ii.item_id NOT GLOB '*[^0-9]*'
          AND s.is_missing = 0
        LIMIT ?;
        ''',
        variables: [Variable(likedLimit)],
      );
      final likedRows = await likedQuery.get();
      final likedIds = likedRows
          .map((r) => int.tryParse(r.data['item_id'] as String))
          .whereType<int>()
          .toSet();

      // 2. Fetch Top Tracks
      final topIdsResult = await _getSongIdsFromCustomQuery(
        '''
        SELECT song_id
        FROM playback_history
        WHERE song_id IN (SELECT id FROM songs WHERE is_missing = 0)
        GROUP BY song_id
        ORDER BY COUNT(*) DESC
        LIMIT ?;
        ''',
        [topLimit],
      );
      final topIds = topIdsResult.toSet();

      // 3. Combine and shuffle
      var combined = {...likedIds, ...topIds}.toList();
      combined.shuffle(Random());

      // 4. Trim to maxTotal
      if (combined.length > maxTotal) {
        combined = combined.sublist(0, maxTotal);
      }

      // 5. If the list is empty, fallback to random songs
      if (combined.isEmpty) {
        final randomRows = await _db.customSelect(
          '''
          SELECT id
          FROM songs
          WHERE is_missing = 0
          ORDER BY RANDOM()
          LIMIT ?;
          ''',
          variables: [Variable(maxTotal)],
        ).get();
        combined = randomRows.map((r) => r.data['id'] as int).toList();
      }

      return await _fetchSongsByIds(combined);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to generate daily mix', cause: e));
    }
  }

  // --- Offline Listening Statistics & Rewind implementations ---

  @override
  Future<Result<ListeningSummary, Failure>> getListeningSummary(
    StatsPeriod period, {
    DateTime? now,
  }) async {
    try {
      final referenceNow = now ?? DateTime.now();
      final window = ListeningDateWindow.forStatsPeriod(period, referenceNow);
      final summary = await _computeSummary(window, referenceNow);
      return Ok(summary);
    } catch (e) {
      return Err(
        UnexpectedFailure('Failed to compute listening summary', cause: e),
      );
    }
  }

  @override
  Future<Result<PlaybackHistoryPage, Failure>> getPlaybackHistory({
    StatsPeriod? period,
    int limit = 50,
    int offset = 0,
    DateTime? now,
  }) async {
    try {
      final referenceNow = now ?? DateTime.now();
      final window = period != null
          ? ListeningDateWindow.forStatsPeriod(period, referenceNow)
          : null;
      final dateFilter = _dateFilterClause(window);

      final countRow = await _db.customSelect(
        '''
            SELECT COUNT(*) AS total
            FROM playback_history ph
            JOIN songs s ON s.id = ph.song_id
            WHERE s.is_missing = 0
              ${dateFilter.sql}
            ''',
        variables: dateFilter.variables,
      ).getSingle();
      final totalCount = (countRow.data['total'] as num?)?.toInt() ?? 0;

      if (totalCount == 0 || offset >= totalCount) {
        return Ok(
          PlaybackHistoryPage(
            entries: const [],
            totalCount: totalCount,
            offset: offset,
            limit: limit,
          ),
        );
      }

      final pageRows = await _db.customSelect(
        '''
            SELECT
              ph.id AS history_id,
              ph.song_id AS song_id,
              ph.timestamp_utc_ms AS timestamp_utc_ms
            FROM playback_history ph
            JOIN songs s ON s.id = ph.song_id
            WHERE s.is_missing = 0
              ${dateFilter.sql}
            ORDER BY ph.timestamp_utc_ms DESC, ph.id DESC
            LIMIT ? OFFSET ?;
            ''',
        variables: [
          ...dateFilter.variables,
          Variable(limit),
          Variable(offset),
        ],
      ).get();

      final songIds =
          pageRows.map((r) => (r.data['song_id'] as num).toInt()).toSet();
      final songsResult = await _fetchSongsByIds(songIds);
      final Map<int, Song> songById;
      switch (songsResult) {
        case Err(error: final e):
          return Err(e);
        case Ok(value: final list):
          songById = {for (final s in list) s.id.value: s};
      }

      final entries = <PlaybackHistoryEntry>[];
      for (final row in pageRows) {
        final historyId = (row.data['history_id'] as num).toInt();
        final songId = (row.data['song_id'] as num).toInt();
        final timestampMs = (row.data['timestamp_utc_ms'] as num).toInt();
        final song = songById[songId];
        if (song == null) {
          continue;
        }
        entries.add(
          PlaybackHistoryEntry(
            historyId: historyId,
            song: song,
            playedAtUtc: DateTime.fromMillisecondsSinceEpoch(
              timestampMs,
              isUtc: true,
            ),
          ),
        );
      }

      return Ok(
        PlaybackHistoryPage(
          entries: entries,
          totalCount: totalCount,
          offset: offset,
          limit: limit,
        ),
      );
    } catch (e) {
      return Err(
        UnexpectedFailure('Failed to fetch playback history', cause: e),
      );
    }
  }

  @override
  Future<Result<ListeningRewind, Failure>> getListeningRewind(
    ListeningRewindPeriod period, {
    DateTime? now,
  }) async {
    try {
      final referenceNow = now ?? DateTime.now();
      final window = ListeningDateWindow.forRewindPeriod(period, referenceNow);
      final summary = await _computeSummary(window, referenceNow);

      if (summary.isEmpty) {
        return Ok(
          ListeningRewind(
            period: period,
            summary: summary,
          ),
        );
      }

      final discoveredArtists = await _computeDiscoveredArtists(
        window,
        summary.topArtists,
      );
      final replay = await _computeReplayHighlight(window);
      final yearDetails = period == ListeningRewindPeriod.year
          ? await _computeYearDetails(window, summary.topArtists)
          : null;
      final coverArtPaths = _collectRewindCovers(summary);

      return Ok(
        ListeningRewind(
          period: period,
          summary: summary,
          discoveredArtists: discoveredArtists,
          replay: replay,
          yearDetails: yearDetails,
          coverArtPaths: coverArtPaths,
        ),
      );
    } catch (e) {
      return Err(
        UnexpectedFailure('Failed to compute listening rewind', cause: e),
      );
    }
  }

  @override
  Future<Result<List<ListeningRewindPeriod>, Failure>>
      getAvailableRewindPeriods({
    DateTime? now,
  }) async {
    try {
      final referenceNow = now ?? DateTime.now();
      final minMs = ListeningRewind.minimumDuration.inMilliseconds;
      final available = <ListeningRewindPeriod>[];

      for (final period in ListeningRewindPeriod.values) {
        final window = ListeningDateWindow.forRewindPeriod(
          period,
          referenceNow,
        );
        final filter = _dateFilterClause(window);
        final row = await _db.customSelect(
          '''
              SELECT
                COUNT(*) AS plays,
                COALESCE(SUM(s.duration_ms), 0) AS total_ms
              FROM playback_history ph
              JOIN songs s ON s.id = ph.song_id
              WHERE s.is_missing = 0
                ${filter.sql};
              ''',
          variables: filter.variables,
        ).getSingle();

        final plays = (row.data['plays'] as num?)?.toInt() ?? 0;
        final totalMs = (row.data['total_ms'] as num?)?.toInt() ?? 0;
        if (plays > 0 && totalMs >= minMs) {
          available.add(period);
        }
      }

      return Ok(available);
    } catch (e) {
      return Err(
        UnexpectedFailure(
          'Failed to check available rewind periods',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<List<int>, Failure>> getAvailableStatsYears() async {
    try {
      final rows = await _db.customSelect(
        '''
        SELECT DISTINCT
          CAST(
            strftime('%Y', ph.timestamp_utc_ms / 1000, 'unixepoch', 'localtime')
            AS INTEGER
          ) AS year_num
        FROM playback_history ph
        JOIN songs s ON s.id = ph.song_id
        WHERE s.is_missing = 0
        ORDER BY year_num DESC;
        ''',
      ).get();

      final years = <int>[];
      for (final row in rows) {
        final year = (row.data['year_num'] as num?)?.toInt();
        if (year != null && year > 0) {
          years.add(year);
        }
      }
      return Ok(years);
    } catch (e) {
      return Err(
        UnexpectedFailure('Failed to fetch available stats years', cause: e),
      );
    }
  }

  // --- Aggregation Helpers ---

  Future<ListeningSummary> _computeSummary(
    ListeningDateWindow window,
    DateTime referenceNow,
  ) async {
    final filter = _dateFilterClause(window);

    final songAggRows = await _db.customSelect(
      '''
          SELECT
            ph.song_id AS song_id,
            s.track_artist_id AS track_artist_id,
            s.album_artist_id AS album_artist_id,
            s.album_id AS album_id,
            s.duration_ms AS duration_ms,
            s.cover_art_path AS cover_art_path,
            COUNT(*) AS play_count,
            SUM(s.duration_ms) AS total_ms,
            MAX(ph.timestamp_utc_ms) AS last_played_ms
          FROM playback_history ph
          JOIN songs s ON s.id = ph.song_id
          WHERE s.is_missing = 0
            ${filter.sql}
          GROUP BY ph.song_id
          ORDER BY total_ms DESC, play_count DESC, last_played_ms DESC, ph.song_id ASC;
          ''',
      variables: filter.variables,
    ).get();

    var totalPlays = 0;
    var totalMs = 0;
    final artistAcc = <String, _ArtistAccumulator>{};
    final albumAcc = <(String, String), _AlbumAccumulator>{};

    final topSongIds = <int>[];
    final songRowPlayCount = <int, int>{};
    final songRowTotalMs = <int, int>{};
    final songRowLastPlayed = <int, int>{};

    for (final row in songAggRows) {
      final songId = (row.data['song_id'] as num).toInt();
      final playCount = (row.data['play_count'] as num).toInt();
      final rowTotalMs = (row.data['total_ms'] as num).toInt();
      final lastPlayedMs = (row.data['last_played_ms'] as num).toInt();
      final rawTrackArtist = (row.data['track_artist_id'] as String?) ?? '';
      final rawAlbumArtist = row.data['album_artist_id'] as String?;
      final rawAlbumId = row.data['album_id'] as String?;
      final coverArtPath = _nonEmptyPath(row.data['cover_art_path'] as String?);

      totalPlays += playCount;
      totalMs += rowTotalMs;

      if (topSongIds.length < _maxTopSongs) {
        topSongIds.add(songId);
        songRowPlayCount[songId] = playCount;
        songRowTotalMs[songId] = rowTotalMs;
        songRowLastPlayed[songId] = lastPlayedMs;
      }

      // Split multi-artist credits without duplicating overall totals.
      final split = splitArtists(rawTrackArtist);
      final artists = split.isEmpty ? const ['Unknown Artist'] : split;
      final seenArtistsForSong = <String>{};
      for (final artistName in artists) {
        final normKey = normalizeArtist(artistName);
        if (!seenArtistsForSong.add(normKey)) {
          continue;
        }
        final entry = artistAcc.putIfAbsent(
          normKey,
          () => _ArtistAccumulator(displayName: artistName),
        );
        entry.playCount += playCount;
        entry.totalMs += rowTotalMs;
        entry.uniqueSongIds.add(songId);
        entry.coverArtPath ??= coverArtPath;
      }

      final trimmedAlbum = rawAlbumId?.trim();
      if (trimmedAlbum != null && trimmedAlbum.isNotEmpty) {
        final effectiveAlbumArtist =
            (rawAlbumArtist != null && rawAlbumArtist.trim().isNotEmpty)
                ? rawAlbumArtist.trim()
                : (rawTrackArtist.trim().isNotEmpty
                    ? rawTrackArtist.trim()
                    : 'Unknown Artist');
        final albumKey = (
          trimmedAlbum.toLowerCase(),
          normalizeArtist(effectiveAlbumArtist),
        );
        final entry = albumAcc.putIfAbsent(
          albumKey,
          () => _AlbumAccumulator(
            albumName: trimmedAlbum,
            artistName: effectiveAlbumArtist,
          ),
        );
        entry.playCount += playCount;
        entry.totalMs += rowTotalMs;
        entry.coverArtPath ??= coverArtPath;
      }
    }

    // Hydrate full Song entities only for top tracks.
    final topSongs = <SongListeningStat>[];
    if (topSongIds.isNotEmpty) {
      final fetchedResult = await _fetchSongsByIds(topSongIds);
      final fetched = fetchedResult.when(
        ok: (list) => list,
        err: (_) => const <Song>[],
      );
      for (final song in fetched) {
        final id = song.id.value;
        topSongs.add(
          SongListeningStat(
            song: song,
            playCount: songRowPlayCount[id] ?? 0,
            totalDuration: Duration(milliseconds: songRowTotalMs[id] ?? 0),
            lastPlayedUtc: songRowLastPlayed[id] != null
                ? DateTime.fromMillisecondsSinceEpoch(
                    songRowLastPlayed[id]!,
                    isUtc: true,
                  )
                : null,
          ),
        );
      }
    }

    final sortedArtists = artistAcc.values
        .map(
          (acc) => ArtistListeningStat(
            name: acc.displayName,
            playCount: acc.playCount,
            totalDuration: Duration(milliseconds: acc.totalMs),
            uniqueTrackCount: acc.uniqueSongIds.length,
            coverArtPath: acc.coverArtPath,
          ),
        )
        .toList()
      ..sort((a, b) {
        final durCmp = b.totalDuration.compareTo(a.totalDuration);
        if (durCmp != 0) {
          return durCmp;
        }
        final playCmp = b.playCount.compareTo(a.playCount);
        if (playCmp != 0) {
          return playCmp;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    final sortedAlbums = albumAcc.values
        .map(
          (acc) => AlbumListeningStat(
            albumName: acc.albumName,
            artistName: acc.artistName,
            playCount: acc.playCount,
            totalDuration: Duration(milliseconds: acc.totalMs),
            coverArtPath: acc.coverArtPath,
          ),
        )
        .toList()
      ..sort((a, b) {
        final durCmp = b.totalDuration.compareTo(a.totalDuration);
        if (durCmp != 0) {
          return durCmp;
        }
        final playCmp = b.playCount.compareTo(a.playCount);
        if (playCmp != 0) {
          return playCmp;
        }
        return a.albumName.toLowerCase().compareTo(b.albumName.toLowerCase());
      });

    // Daily activity buckets (at most 1 row per active calendar day).
    final dayRows = await _db.customSelect(
      '''
          SELECT
            date(ph.timestamp_utc_ms / 1000, 'unixepoch', 'localtime') AS local_day,
            COUNT(*) AS play_count,
            SUM(s.duration_ms) AS total_ms
          FROM playback_history ph
          JOIN songs s ON s.id = ph.song_id
          WHERE s.is_missing = 0
            ${filter.sql}
          GROUP BY local_day
          ORDER BY local_day ASC;
          ''',
      variables: filter.variables,
    ).get();

    final dailyActivity = <DailyListeningBucket>[];
    final weekdayTotals = <int, Duration>{};
    final monthlyTotals = <int, Duration>{};
    var activeDaysCount = 0;

    for (final row in dayRows) {
      final dayStr = row.data['local_day'] as String?;
      if (dayStr == null) {
        continue;
      }
      final parsed = DateTime.tryParse(dayStr);
      if (parsed == null) {
        continue;
      }
      final playCount = (row.data['play_count'] as num).toInt();
      final dayMs = (row.data['total_ms'] as num).toInt();
      final dayDuration = Duration(milliseconds: dayMs);

      dailyActivity.add(
        DailyListeningBucket(
          date: parsed,
          playCount: playCount,
          totalDuration: dayDuration,
        ),
      );

      if (playCount > 0) {
        activeDaysCount++;
        weekdayTotals[parsed.weekday] =
            (weekdayTotals[parsed.weekday] ?? Duration.zero) + dayDuration;
        monthlyTotals[parsed.month] =
            (monthlyTotals[parsed.month] ?? Duration.zero) + dayDuration;
      }
    }

    int windowDaysCount;
    if (window.isBounded) {
      windowDaysCount = window.dayCount;
    } else if (dailyActivity.isNotEmpty) {
      final first = dailyActivity.first.date;
      windowDaysCount = DateTime.utc(
            referenceNow.year,
            referenceNow.month,
            referenceNow.day,
          )
              .difference(DateTime.utc(first.year, first.month, first.day))
              .inDays +
          1;
    } else {
      windowDaysCount = 0;
    }

    Duration? previousDuration;
    if (window.hasPreviousWindow) {
      final prevRow = await _db.customSelect(
        '''
            SELECT COALESCE(SUM(s.duration_ms), 0) AS total_ms
            FROM playback_history ph
            JOIN songs s ON s.id = ph.song_id
            WHERE s.is_missing = 0
              AND ph.timestamp_utc_ms >= ?
              AND ph.timestamp_utc_ms < ?;
            ''',
        variables: [
          Variable(window.previousStartUtcMs!),
          Variable(window.previousEndUtcMs!),
        ],
      ).getSingle();
      final prevMs = (prevRow.data['total_ms'] as num?)?.toInt() ?? 0;
      previousDuration = Duration(milliseconds: prevMs);
    }

    return ListeningSummary(
      window: window,
      totalDuration: Duration(milliseconds: totalMs),
      totalPlays: totalPlays,
      uniqueSongsCount: songAggRows.length,
      uniqueArtistsCount: sortedArtists.length,
      uniqueAlbumsCount: sortedAlbums.length,
      activeDaysCount: activeDaysCount,
      windowDaysCount: windowDaysCount,
      previousDuration: previousDuration,
      dailyActivity: dailyActivity,
      weekdayTotals: weekdayTotals,
      monthlyTotals: monthlyTotals,
      topSongs: topSongs,
      topArtists: sortedArtists.take(_maxTopArtists).toList(),
      topAlbums: sortedAlbums.take(_maxTopAlbums).toList(),
    );
  }

  Future<List<ArtistListeningStat>> _computeDiscoveredArtists(
    ListeningDateWindow window,
    List<ArtistListeningStat> topArtists,
  ) async {
    final startMs = window.startUtcMs;
    final endMs = window.endUtcMs;
    if (startMs == null || endMs == null || topArtists.isEmpty) {
      return const [];
    }

    final priorRow = await _db.customSelect(
      '''
          SELECT EXISTS(
            SELECT 1
            FROM playback_history ph
            JOIN songs s ON s.id = ph.song_id
            WHERE s.is_missing = 0
              AND ph.timestamp_utc_ms < ?
          ) AS has_prior;
          ''',
      variables: [Variable(startMs)],
    ).getSingle();
    final hasPrior = ((priorRow.data['has_prior'] as num?)?.toInt() ?? 0) == 1;
    if (!hasPrior) {
      return const [];
    }

    final earliestRows = await _db.customSelect(
      '''
          SELECT
            s.track_artist_id AS track_artist_id,
            MIN(ph.timestamp_utc_ms) AS first_ms
          FROM playback_history ph
          JOIN songs s ON s.id = ph.song_id
          WHERE s.is_missing = 0
            AND ph.timestamp_utc_ms < ?
          GROUP BY s.track_artist_id;
          ''',
      variables: [Variable(endMs)],
    ).get();

    final earliestByNormArtist = <String, int>{};
    for (final row in earliestRows) {
      final rawArtist = (row.data['track_artist_id'] as String?) ?? '';
      final firstMs = (row.data['first_ms'] as num).toInt();
      final split = splitArtists(rawArtist);
      final artists = split.isEmpty ? const ['Unknown Artist'] : split;
      for (final name in artists) {
        final norm = normalizeArtist(name);
        final prev = earliestByNormArtist[norm];
        if (prev == null || firstMs < prev) {
          earliestByNormArtist[norm] = firstMs;
        }
      }
    }

    return [
      for (final artist in topArtists)
        if ((earliestByNormArtist[normalizeArtist(artist.name)] ?? 0) >=
            startMs)
          artist,
    ];
  }

  Future<RewindReplayHighlight?> _computeReplayHighlight(
    ListeningDateWindow window,
  ) async {
    final filter = _dateFilterClause(window);
    final rows = await _db.customSelect(
      '''
          SELECT
            ph.song_id AS song_id,
            date(ph.timestamp_utc_ms / 1000, 'unixepoch', 'localtime') AS local_day,
            COUNT(*) AS plays,
            MAX(ph.timestamp_utc_ms) AS latest_ms
          FROM playback_history ph
          JOIN songs s ON s.id = ph.song_id
          WHERE s.is_missing = 0
            ${filter.sql}
          GROUP BY ph.song_id, local_day
          HAVING COUNT(*) >= ?
          ORDER BY plays DESC, latest_ms DESC
          LIMIT 1;
          ''',
      variables: [
        ...filter.variables,
        const Variable(ListeningRewind.minimumSingleDayReplays),
      ],
    ).get();

    final row = rows.firstOrNull;
    if (row == null) {
      return null;
    }

    final songId = (row.data['song_id'] as num).toInt();
    final dayStr = row.data['local_day'] as String?;
    final plays = (row.data['plays'] as num).toInt();
    final parsedDay = dayStr != null ? DateTime.tryParse(dayStr) : null;
    if (parsedDay == null) {
      return null;
    }

    final songResult = await _fetchSongsByIds([songId]);
    final song = songResult.when(
      ok: (list) => list.firstOrNull,
      err: (_) => null,
    );
    if (song == null) {
      return null;
    }

    return RewindReplayHighlight(
      song: song,
      day: parsedDay,
      plays: plays,
    );
  }

  Future<RewindYearDetails> _computeYearDetails(
    ListeningDateWindow window,
    List<ArtistListeningStat> topArtists,
  ) async {
    final filter = _dateFilterClause(window);
    final artistLookup = <String, ArtistListeningStat>{
      for (final artist in topArtists) normalizeArtist(artist.name): artist,
    };

    // 1. First play of the year.
    final firstRows = await _db.customSelect(
      '''
          SELECT
            ph.song_id AS song_id,
            ph.timestamp_utc_ms AS timestamp_utc_ms
          FROM playback_history ph
          JOIN songs s ON s.id = ph.song_id
          WHERE s.is_missing = 0
            ${filter.sql}
          ORDER BY ph.timestamp_utc_ms ASC, ph.id ASC
          LIMIT 1;
          ''',
      variables: filter.variables,
    ).get();

    RewindFirstPlayHighlight? firstPlay;
    final firstRow = firstRows.firstOrNull;
    if (firstRow != null) {
      final songId = (firstRow.data['song_id'] as num).toInt();
      final tsMs = (firstRow.data['timestamp_utc_ms'] as num).toInt();
      final songResult = await _fetchSongsByIds([songId]);
      final song = songResult.when(
        ok: (list) => list.firstOrNull,
        err: (_) => null,
      );
      if (song != null) {
        firstPlay = RewindFirstPlayHighlight(
          song: song,
          playedAtUtc: DateTime.fromMillisecondsSinceEpoch(tsMs, isUtc: true),
        );
      }
    }

    // 2. Daily artist breakdown for monthly winners & loyal artist.
    final artistDayRows = await _db.customSelect(
      '''
          SELECT
            date(ph.timestamp_utc_ms / 1000, 'unixepoch', 'localtime') AS local_day,
            s.track_artist_id AS track_artist_id,
            s.cover_art_path AS cover_art_path,
            COUNT(*) AS play_count,
            SUM(s.duration_ms) AS total_ms
          FROM playback_history ph
          JOIN songs s ON s.id = ph.song_id
          WHERE s.is_missing = 0
            ${filter.sql}
          GROUP BY local_day, s.track_artist_id;
          ''',
      variables: filter.variables,
    ).get();

    final monthlyTotals = <int, Map<String, _ArtistAccumulator>>{};
    final artistDays = <String, Set<String>>{};
    final artistTotals = <String, _ArtistAccumulator>{};

    for (final row in artistDayRows) {
      final dayStr = row.data['local_day'] as String?;
      if (dayStr == null) {
        continue;
      }
      final parsed = DateTime.tryParse(dayStr);
      if (parsed == null) {
        continue;
      }
      final rawArtist = (row.data['track_artist_id'] as String?) ?? '';
      final playCount = (row.data['play_count'] as num).toInt();
      final totalMs = (row.data['total_ms'] as num).toInt();
      final coverArtPath = _nonEmptyPath(row.data['cover_art_path'] as String?);

      final split = splitArtists(rawArtist);
      final artists = split.isEmpty ? const ['Unknown Artist'] : split;
      final seenForRow = <String>{};

      final monthMap = monthlyTotals.putIfAbsent(
        parsed.month,
        () => <String, _ArtistAccumulator>{},
      );

      for (final name in artists) {
        final norm = normalizeArtist(name);
        if (!seenForRow.add(norm)) {
          continue;
        }
        final mAcc = monthMap.putIfAbsent(
          norm,
          () => _ArtistAccumulator(displayName: name),
        );
        mAcc.playCount += playCount;
        mAcc.totalMs += totalMs;
        mAcc.coverArtPath ??= coverArtPath;

        artistDays.putIfAbsent(norm, () => <String>{}).add(dayStr);
        final aAcc = artistTotals.putIfAbsent(
          norm,
          () => _ArtistAccumulator(displayName: name),
        );
        aAcc.playCount += playCount;
        aAcc.totalMs += totalMs;
        aAcc.coverArtPath ??= coverArtPath;
      }
    }

    final monthlyTopArtists = <int, ArtistListeningStat>{};
    for (final monthEntry in monthlyTotals.entries) {
      _ArtistAccumulator? winner;
      String? winnerNorm;
      for (final artistEntry in monthEntry.value.entries) {
        final candidate = artistEntry.value;
        if (winner == null ||
            candidate.totalMs > winner.totalMs ||
            (candidate.totalMs == winner.totalMs &&
                candidate.playCount > winner.playCount)) {
          winner = candidate;
          winnerNorm = artistEntry.key;
        }
      }
      if (winner != null && winnerNorm != null) {
        final existing = artistLookup[winnerNorm];
        monthlyTopArtists[monthEntry.key] = existing ??
            ArtistListeningStat(
              name: winner.displayName,
              playCount: winner.playCount,
              totalDuration: Duration(milliseconds: winner.totalMs),
              uniqueTrackCount: 0,
              coverArtPath: winner.coverArtPath,
            );
      }
    }

    String? loyalNorm;
    var loyalDaysCount = 0;
    var loyalMs = 0;
    for (final entry in artistDays.entries) {
      final daysCount = entry.value.length;
      final ms = artistTotals[entry.key]?.totalMs ?? 0;
      if (daysCount > loyalDaysCount ||
          (daysCount == loyalDaysCount && ms > loyalMs)) {
        loyalNorm = entry.key;
        loyalDaysCount = daysCount;
        loyalMs = ms;
      }
    }

    ArtistListeningStat? loyalArtist;
    if (loyalNorm != null && loyalDaysCount > 1) {
      final acc = artistTotals[loyalNorm]!;
      loyalArtist = artistLookup[loyalNorm] ??
          ArtistListeningStat(
            name: acc.displayName,
            playCount: acc.playCount,
            totalDuration: Duration(milliseconds: acc.totalMs),
            uniqueTrackCount: 0,
            coverArtPath: acc.coverArtPath,
          );
    }

    return RewindYearDetails(
      monthlyTopArtists: monthlyTopArtists,
      loyalArtist: loyalArtist,
      loyalArtistDays: loyalArtist != null ? loyalDaysCount : 0,
      firstPlay: firstPlay,
    );
  }

  List<String> _collectRewindCovers(ListeningSummary summary) {
    final covers = <String>{};
    void tryAdd(String? path) {
      final clean = _nonEmptyPath(path);
      if (clean != null && covers.length < _maxRewindCovers) {
        covers.add(clean);
      }
    }

    for (final songStat in summary.topSongs) {
      tryAdd(songStat.song.coverArtPath);
    }
    for (final albumStat in summary.topAlbums) {
      tryAdd(albumStat.coverArtPath);
    }
    for (final artistStat in summary.topArtists) {
      tryAdd(artistStat.coverArtPath);
    }
    return covers.toList(growable: false);
  }

  _SqlFilter _dateFilterClause(ListeningDateWindow? window) {
    if (window == null || !window.isBounded) {
      return const _SqlFilter('', []);
    }
    return _SqlFilter(
      'AND ph.timestamp_utc_ms >= ? AND ph.timestamp_utc_ms < ?',
      [
        Variable(window.startUtcMs!),
        Variable(window.endUtcMs!),
      ],
    );
  }

  String? _nonEmptyPath(String? path) {
    if (path == null) {
      return null;
    }
    final trimmed = path.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Executes a custom SELECT that returns a single 'song_id' column and
  /// extracts the list of IDs as ints. Since schema 15, song_id columns
  /// are INTEGER (the stable rowid-alias id).
  Future<List<int>> _getSongIdsFromCustomQuery(
    String sql,
    List<Object?> args,
  ) async {
    final results = await _db
        .customSelect(
          sql,
          variables: args.map((a) => Variable(a)).toList(),
        )
        .get();
    return results.map((r) => r.data['song_id'] as int).toList();
  }

  /// Fetches full non-missing [SongRow]s by [ids] and preserves the caller's
  /// exact ordering. Skips rows that no longer exist or fail to map.
  Future<Result<List<Song>, Failure>> _fetchSongsByIds(
    Iterable<int> ids,
  ) async {
    final orderedIds = ids.toList();
    if (orderedIds.isEmpty) {
      return const Ok([]);
    }

    final rowById = <int, SongRow>{};
    const chunkSize = 500;
    for (var i = 0; i < orderedIds.length; i += chunkSize) {
      final chunk = orderedIds.sublist(
        i,
        min(i + chunkSize, orderedIds.length),
      );
      final rows = await (_db.select(_db.songs)
            ..where((t) => t.id.isIn(chunk) & t.isMissing.equals(false)))
          .get();
      for (final row in rows) {
        rowById[row.id] = row;
      }
    }

    final songs = <Song>[];
    for (final id in orderedIds) {
      final row = rowById[id];
      if (row == null) {
        continue;
      }
      final result = _songMapper.toEntity(row);
      if (result.isOk) {
        songs.add(result.valueOrNull!);
      } else {
        CrashLogger.logEvent(
          'user_metrics',
          'Skipping invalid song row id=$id',
        );
      }
    }
    return Ok(songs);
  }
}

final class _SqlFilter {
  const _SqlFilter(this.sql, this.variables);

  final String sql;
  final List<Variable<Object>> variables;
}

final class _ArtistAccumulator {
  _ArtistAccumulator({required this.displayName});

  final String displayName;
  int playCount = 0;
  int totalMs = 0;
  final Set<int> uniqueSongIds = <int>{};
  String? coverArtPath;
}

final class _AlbumAccumulator {
  _AlbumAccumulator({
    required this.albumName,
    required this.artistName,
  });

  final String albumName;
  final String artistName;
  int playCount = 0;
  int totalMs = 0;
  String? coverArtPath;
}

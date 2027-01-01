import 'song.dart';

/// Supported time windows for the Listening Statistics screen.
enum StatsPeriodKind {
  sevenDays,
  thirtyDays,
  year,
  allTime,
}

/// Filter value identifying a listening statistics period.
///
/// Implements value equality so it can safely serve as a Riverpod `.family`
/// parameter.
final class StatsPeriod {
  const StatsPeriod._(this.kind, [this.year]);

  const StatsPeriod.sevenDays() : this._(StatsPeriodKind.sevenDays);

  const StatsPeriod.thirtyDays() : this._(StatsPeriodKind.thirtyDays);

  const StatsPeriod.year(int year) : this._(StatsPeriodKind.year, year);

  const StatsPeriod.allTime() : this._(StatsPeriodKind.allTime);

  final StatsPeriodKind kind;
  final int? year;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StatsPeriod && other.kind == kind && other.year == year);

  @override
  int get hashCode => Object.hash(kind, year);
}

/// Rolling and calendar windows available for the dynamic Listening Rewind.
enum ListeningRewindPeriod {
  weeks(28),
  quarter(91),
  halfYear(182),
  year(0);

  const ListeningRewindPeriod(this.days);

  /// Rolling window length in calendar days, or `0` for the current calendar
  /// year.
  final int days;
}

/// Local calendar boundaries for a stats or Rewind query, with precomputed
/// UTC epoch millisecond bounds (`[startUtcMs, endUtcMs)`).
final class ListeningDateWindow {
  const ListeningDateWindow({
    required this.start,
    required this.end,
    required this.previousStart,
    required this.previousEnd,
  });

  factory ListeningDateWindow.forStatsPeriod(
    StatsPeriod period,
    DateTime now,
  ) {
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    switch (period.kind) {
      case StatsPeriodKind.sevenDays:
        final start = DateTime(tomorrow.year, tomorrow.month, tomorrow.day - 7);
        final prevStart = DateTime(start.year, start.month, start.day - 7);
        return ListeningDateWindow(
          start: start,
          end: tomorrow,
          previousStart: prevStart,
          previousEnd: start,
        );
      case StatsPeriodKind.thirtyDays:
        final start = DateTime(
          tomorrow.year,
          tomorrow.month,
          tomorrow.day - 30,
        );
        final prevStart = DateTime(start.year, start.month, start.day - 30);
        return ListeningDateWindow(
          start: start,
          end: tomorrow,
          previousStart: prevStart,
          previousEnd: start,
        );
      case StatsPeriodKind.year:
        final targetYear = period.year ?? now.year;
        final start = DateTime(targetYear);
        if (targetYear == now.year) {
          return ListeningDateWindow(
            start: start,
            end: tomorrow,
            previousStart: DateTime(targetYear - 1),
            previousEnd: DateTime(targetYear - 1, now.month, now.day + 1),
          );
        }
        return ListeningDateWindow(
          start: start,
          end: DateTime(targetYear + 1),
          previousStart: DateTime(targetYear - 1),
          previousEnd: DateTime(targetYear),
        );
      case StatsPeriodKind.allTime:
        return const ListeningDateWindow(
          start: null,
          end: null,
          previousStart: null,
          previousEnd: null,
        );
    }
  }

  factory ListeningDateWindow.forRewindPeriod(
    ListeningRewindPeriod period,
    DateTime now,
  ) {
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    if (period == ListeningRewindPeriod.year) {
      return ListeningDateWindow(
        start: DateTime(now.year),
        end: tomorrow,
        previousStart: DateTime(now.year - 1),
        previousEnd: DateTime(now.year - 1, now.month, now.day + 1),
      );
    }
    final start = DateTime(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day - period.days,
    );
    return ListeningDateWindow(
      start: start,
      end: tomorrow,
      previousStart: DateTime(
        start.year,
        start.month,
        start.day - period.days,
      ),
      previousEnd: start,
    );
  }

  final DateTime? start;
  final DateTime? end;
  final DateTime? previousStart;
  final DateTime? previousEnd;

  bool get isBounded => start != null && end != null;

  bool get hasPreviousWindow => previousStart != null && previousEnd != null;

  int? get startUtcMs => start?.toUtc().millisecondsSinceEpoch;

  int? get endUtcMs => end?.toUtc().millisecondsSinceEpoch;

  int? get previousStartUtcMs => previousStart?.toUtc().millisecondsSinceEpoch;

  int? get previousEndUtcMs => previousEnd?.toUtc().millisecondsSinceEpoch;

  /// Number of calendar days covered by this window, DST-safe.
  int get dayCount {
    final s = start;
    final e = end;
    if (s == null || e == null) {
      return 0;
    }
    return (e.difference(s).inHours / 24).round();
  }
}

/// Aggregated listening metrics for a single song.
final class SongListeningStat {
  const SongListeningStat({
    required this.song,
    required this.playCount,
    required this.totalDuration,
    this.lastPlayedUtc,
  });

  final Song song;
  final int playCount;
  final Duration totalDuration;
  final DateTime? lastPlayedUtc;
}

/// Aggregated listening metrics for a single artist (after splitting credits).
final class ArtistListeningStat {
  const ArtistListeningStat({
    required this.name,
    required this.playCount,
    required this.totalDuration,
    required this.uniqueTrackCount,
    this.coverArtPath,
  });

  final String name;
  final int playCount;
  final Duration totalDuration;
  final int uniqueTrackCount;
  final String? coverArtPath;
}

/// Aggregated listening metrics for a single album.
final class AlbumListeningStat {
  const AlbumListeningStat({
    required this.albumName,
    required this.artistName,
    required this.playCount,
    required this.totalDuration,
    this.coverArtPath,
  });

  final String albumName;
  final String artistName;
  final int playCount;
  final Duration totalDuration;
  final String? coverArtPath;
}

/// Aggregated listening metrics for one local calendar day.
final class DailyListeningBucket {
  const DailyListeningBucket({
    required this.date,
    required this.playCount,
    required this.totalDuration,
  });

  final DateTime date;
  final int playCount;
  final Duration totalDuration;
}

/// A single chronological play event joined with its non-missing [Song].
final class PlaybackHistoryEntry {
  const PlaybackHistoryEntry({
    required this.historyId,
    required this.song,
    required this.playedAtUtc,
  });

  final int historyId;
  final Song song;
  final DateTime playedAtUtc;
}

/// Paginated slice of chronological playback history.
final class PlaybackHistoryPage {
  const PlaybackHistoryPage({
    required this.entries,
    required this.totalCount,
    required this.offset,
    required this.limit,
  });

  final List<PlaybackHistoryEntry> entries;
  final int totalCount;
  final int offset;
  final int limit;

  bool get hasMore => offset + entries.length < totalCount;
}

/// Complete aggregated summary for a statistics period or Rewind window.
final class ListeningSummary {
  const ListeningSummary({
    required this.window,
    required this.totalDuration,
    required this.totalPlays,
    required this.uniqueSongsCount,
    required this.uniqueArtistsCount,
    required this.uniqueAlbumsCount,
    required this.activeDaysCount,
    required this.windowDaysCount,
    this.previousDuration,
    this.dailyActivity = const [],
    this.weekdayTotals = const {},
    this.monthlyTotals = const {},
    this.topSongs = const [],
    this.topArtists = const [],
    this.topAlbums = const [],
  });

  final ListeningDateWindow window;
  final Duration totalDuration;
  final int totalPlays;
  final int uniqueSongsCount;
  final int uniqueArtistsCount;
  final int uniqueAlbumsCount;
  final int activeDaysCount;
  final int windowDaysCount;
  final Duration? previousDuration;
  final List<DailyListeningBucket> dailyActivity;

  /// Local weekday (`DateTime.monday` .. `DateTime.sunday`) to total duration.
  final Map<int, Duration> weekdayTotals;

  /// Calendar month (`1` .. `12`) to total duration.
  final Map<int, Duration> monthlyTotals;

  final List<SongListeningStat> topSongs;
  final List<ArtistListeningStat> topArtists;
  final List<AlbumListeningStat> topAlbums;

  bool get isEmpty => totalPlays <= 0;

  int get totalMinutes => (totalDuration.inMilliseconds / 60000).round();

  /// Signed percentage change compared to the previous matching window, or
  /// `null` when no previous window applies or has zero recorded time.
  int? get changePercent {
    final prev = previousDuration;
    if (!window.hasPreviousWindow || prev == null) {
      return null;
    }
    final prevMs = prev.inMilliseconds;
    if (prevMs <= 0) {
      return null;
    }
    return (((totalDuration.inMilliseconds - prevMs) * 100) / prevMs).round();
  }

  /// Percentage of calendar days in the window with at least one play.
  int get activeDaySharePercent {
    if (windowDaysCount <= 0) {
      return 0;
    }
    return ((activeDaysCount * 100) / windowDaysCount).round().clamp(0, 100);
  }

  /// Share of total listening time represented by the #1 artist (0..100).
  double get topArtistSharePercent {
    final totalMs = totalDuration.inMilliseconds;
    if (topArtists.isEmpty || totalMs <= 0) {
      return 0.0;
    }
    return ((topArtists.first.totalDuration.inMilliseconds * 100) / totalMs)
        .clamp(0.0, 100.0);
  }

  /// Concentration ratio: share of total listening time spent on the top 5
  /// songs (0..100).
  double get topFiveSongsSharePercent {
    final totalMs = totalDuration.inMilliseconds;
    if (topSongs.isEmpty || totalMs <= 0) {
      return 0.0;
    }
    var topMs = 0;
    for (final stat in topSongs.take(5)) {
      topMs += stat.totalDuration.inMilliseconds;
    }
    return ((topMs * 100) / totalMs).clamp(0.0, 100.0);
  }

  /// Day with the longest estimated listening duration in the window.
  DailyListeningBucket? get peakDay {
    DailyListeningBucket? best;
    for (final day in dailyActivity) {
      if (day.playCount <= 0) {
        continue;
      }
      if (best == null ||
          day.totalDuration > best.totalDuration ||
          (day.totalDuration == best.totalDuration &&
              day.playCount > best.playCount)) {
        best = day;
      }
    }
    return best;
  }

  /// Weekday (`DateTime.monday` .. `DateTime.sunday`) with the most listening.
  int? get favoriteWeekday {
    int? bestDay;
    Duration? bestDuration;
    for (final entry in weekdayTotals.entries) {
      if (entry.value <= Duration.zero) {
        continue;
      }
      if (bestDuration == null || entry.value > bestDuration) {
        bestDay = entry.key;
        bestDuration = entry.value;
      }
    }
    return bestDay;
  }

  /// Month (`1` .. `12`) with the most listening.
  int? get biggestMonth {
    int? bestMonth;
    Duration? bestDuration;
    for (final entry in monthlyTotals.entries) {
      if (entry.value <= Duration.zero) {
        continue;
      }
      if (bestDuration == null || entry.value > bestDuration) {
        bestMonth = entry.key;
        bestDuration = entry.value;
      }
    }
    return bestMonth;
  }

  /// Longest run of consecutive local calendar days with at least one play.
  int get longestStreakDays {
    if (dailyActivity.isEmpty) {
      return 0;
    }
    final activeDates = <DateTime>[
      for (final day in dailyActivity)
        if (day.playCount > 0)
          DateTime.utc(day.date.year, day.date.month, day.date.day),
    ]..sort();

    if (activeDates.isEmpty) {
      return 0;
    }

    var longest = 0;
    var current = 0;
    DateTime? prev;
    for (final day in activeDates) {
      if (prev != null && day == prev) {
        continue;
      }
      if (prev != null && day.difference(prev).inDays == 1) {
        current++;
      } else {
        current = 1;
      }
      if (current > longest) {
        longest = current;
      }
      prev = day;
    }
    return longest;
  }
}

/// Most plays a single track received during one local calendar day.
final class RewindReplayHighlight {
  const RewindReplayHighlight({
    required this.song,
    required this.day,
    required this.plays,
  });

  final Song song;
  final DateTime day;
  final int plays;
}

/// Earliest recorded track in a year-in-review window.
final class RewindFirstPlayHighlight {
  const RewindFirstPlayHighlight({
    required this.song,
    required this.playedAtUtc,
  });

  final Song song;
  final DateTime playedAtUtc;
}

/// Additional highlights computed only for a calendar-year Rewind.
final class RewindYearDetails {
  const RewindYearDetails({
    this.monthlyTopArtists = const {},
    this.loyalArtist,
    this.loyalArtistDays = 0,
    this.firstPlay,
  });

  final Map<int, ArtistListeningStat> monthlyTopArtists;
  final ArtistListeningStat? loyalArtist;
  final int loyalArtistDays;
  final RewindFirstPlayHighlight? firstPlay;
}

/// Dynamic recap model derived from offline listening history.
final class ListeningRewind {
  const ListeningRewind({
    required this.period,
    required this.summary,
    this.discoveredArtists = const [],
    this.replay,
    this.yearDetails,
    this.coverArtPaths = const [],
  });

  /// Minimum estimated listening time required to offer a story.
  static const Duration minimumDuration = Duration(minutes: 1);

  /// Minimum single-day plays to highlight a track as an obsession replay.
  static const int minimumSingleDayReplays = 3;

  final ListeningRewindPeriod period;
  final ListeningSummary summary;
  final List<ArtistListeningStat> discoveredArtists;
  final RewindReplayHighlight? replay;
  final RewindYearDetails? yearDetails;
  final List<String> coverArtPaths;

  bool get isEmpty =>
      summary.totalPlays <= 0 || summary.totalDuration < minimumDuration;
}

/// Combined feed displayed on the For You screen.
final class ForYouFeed {
  const ForYouFeed({
    required this.recentlyPlayed,
    required this.topTracks,
    required this.dailyMix,
    this.topTrackStats = const [],
  });

  final List<Song> recentlyPlayed;
  final List<Song> topTracks;
  final List<Song> dailyMix;
  final List<SongListeningStat> topTrackStats;

  bool get isEmpty =>
      recentlyPlayed.isEmpty && topTracks.isEmpty && dailyMix.isEmpty;
}

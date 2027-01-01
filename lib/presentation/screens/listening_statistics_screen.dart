import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../domain/entities/listening_stats.dart';
import '../../domain/entities/queue_source.dart';
import '../../domain/entities/song.dart';
import '../providers/listening_stats_providers.dart';
import '../providers/playback_providers.dart';
import '../theme/nexo_tokens.dart';
import '../widgets/soft_card.dart';
import '../widgets/song_context_menu.dart';
import 'listening_rewind_screen.dart';

enum _StatsSectionTab { overview, history }

class ListeningStatisticsScreen extends ConsumerStatefulWidget {
  const ListeningStatisticsScreen({super.key});

  @override
  ConsumerState<ListeningStatisticsScreen> createState() =>
      _ListeningStatisticsScreenState();
}

class _ListeningStatisticsScreenState
    extends ConsumerState<ListeningStatisticsScreen> {
  _StatsSectionTab _tab = _StatsSectionTab.overview;
  StatsPeriodKind _kind = StatsPeriodKind.sevenDays;
  int _selectedYear = DateTime.now().year;

  StatsPeriod get _activePeriod {
    switch (_kind) {
      case StatsPeriodKind.sevenDays:
        return const StatsPeriod.sevenDays();
      case StatsPeriodKind.thirtyDays:
        return const StatsPeriod.thirtyDays();
      case StatsPeriodKind.year:
        return StatsPeriod.year(_selectedYear);
      case StatsPeriodKind.allTime:
        return const StatsPeriod.allTime();
    }
  }

  String _periodTitle(StatsPeriod period) {
    switch (period.kind) {
      case StatsPeriodKind.sevenDays:
        return 'Last 7 days';
      case StatsPeriodKind.thirtyDays:
        return 'Last 30 days';
      case StatsPeriodKind.year:
        return '${period.year ?? DateTime.now().year}';
      case StatsPeriodKind.allTime:
        return 'All time';
    }
  }

  Future<void> _playSongs(List<Song> songs, int startIndex) async {
    if (songs.isEmpty) {
      return;
    }
    final error = await ref.read(playbackControllerProvider.notifier).playSongs(
          queueIdStr: 'stats_queue_${DateTime.now().millisecondsSinceEpoch}',
          songs: songs,
          startIndex: startIndex,
          source: const ManualQueueSource(),
        );
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  Future<void> _saveTopTracksPlaylist(
    List<Song> songs,
    StatsPeriod period,
  ) async {
    if (songs.isEmpty) {
      return;
    }
    final name = 'Top Tracks · ${_periodTitle(period)}';
    final res = await ref
        .read(statsActionsControllerProvider)
        .saveTracksAsPlaylist(name: name, songs: songs);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.error ?? 'Saved playlist "${res.playlist?.name ?? name}"',
        ),
      ),
    );
  }

  void _openContextMenu(Song song) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => SongContextMenu(song: song),
      ),
    );
  }

  void _openRewind(ListeningRewindPeriod period) {
    unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ListeningRewindScreen(period: period),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final period = _activePeriod;
    final availableYears =
        ref.watch(availableStatsYearsProvider).valueOrNull ?? const <int>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Listening Statistics'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<_StatsSectionTab>(
                  segments: const [
                    ButtonSegment(
                      value: _StatsSectionTab.overview,
                      icon: Icon(Icons.bar_chart_rounded, size: 18),
                      label: Text('Overview'),
                    ),
                    ButtonSegment(
                      value: _StatsSectionTab.history,
                      icon: Icon(Icons.history_rounded, size: 18),
                      label: Text('History'),
                    ),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (selected) {
                    setState(() => _tab = selected.first);
                  },
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<StatsPeriodKind>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: StatsPeriodKind.sevenDays,
                        label: Text('7D'),
                      ),
                      ButtonSegment(
                        value: StatsPeriodKind.thirtyDays,
                        label: Text('30D'),
                      ),
                      ButtonSegment(
                        value: StatsPeriodKind.year,
                        label: Text('Year'),
                      ),
                      ButtonSegment(
                        value: StatsPeriodKind.allTime,
                        label: Text('All'),
                      ),
                    ],
                    selected: {_kind},
                    onSelectionChanged: (selected) {
                      setState(() => _kind = selected.first);
                    },
                  ),
                ),
                if (_kind == StatsPeriodKind.year)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _YearSwitcher(
                      selectedYear: _selectedYear,
                      availableYears: availableYears,
                      onChanged: (y) => setState(() => _selectedYear = y),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _tab == _StatsSectionTab.overview
                ? _OverviewTab(
                    period: period,
                    periodLabel: _periodTitle(period),
                    onPlaySongs: _playSongs,
                    onSavePlaylist: (songs) =>
                        _saveTopTracksPlaylist(songs, period),
                    onContextMenu: _openContextMenu,
                    onOpenRewind: _openRewind,
                  )
                : _HistoryTab(
                    period: period,
                    onPlaySong: (song) => _playSongs([song], 0),
                    onContextMenu: _openContextMenu,
                  ),
          ),
        ],
      ),
    );
  }
}

class _YearSwitcher extends StatelessWidget {
  const _YearSwitcher({
    required this.selectedYear,
    required this.availableYears,
    required this.onChanged,
  });

  final int selectedYear;
  final List<int> availableYears;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final currentYear = DateTime.now().year;
    final minYear = availableYears.isEmpty
        ? currentYear - 10
        : availableYears.reduce(math.min);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Calendar year',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Previous year',
              onPressed: selectedYear > minYear
                  ? () => onChanged(selectedYear - 1)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text(
              '$selectedYear',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            IconButton(
              tooltip: 'Next year',
              onPressed: selectedYear < currentYear
                  ? () => onChanged(selectedYear + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab({
    required this.period,
    required this.periodLabel,
    required this.onPlaySongs,
    required this.onSavePlaylist,
    required this.onContextMenu,
    required this.onOpenRewind,
  });

  final StatsPeriod period;
  final String periodLabel;
  final Future<void> Function(List<Song> songs, int startIndex) onPlaySongs;
  final Future<void> Function(List<Song> songs) onSavePlaylist;
  final ValueChanged<Song> onContextMenu;
  final ValueChanged<ListeningRewindPeriod> onOpenRewind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(listeningSummaryProvider(period));
    final rewindPeriods =
        ref.watch(availableRewindPeriodsProvider).valueOrNull ??
            const <ListeningRewindPeriod>[];

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(listeningSummaryProvider(period));
        ref.invalidate(availableRewindPeriodsProvider);
        await ref.read(listeningSummaryProvider(period).future);
      },
      child: summaryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ListView(
          children: [
            const SizedBox(height: 64),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(PhosphorIconsRegular.warning, size: 42),
                    const SizedBox(height: 12),
                    Text(
                      err.toString(),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () =>
                          ref.invalidate(listeningSummaryProvider(period)),
                      icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        data: (summary) {
          if (summary.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (rewindPeriods.isNotEmpty) ...[
                  _RewindStripSection(
                    periods: rewindPeriods,
                    onTap: onOpenRewind,
                  ),
                  const SizedBox(height: 20),
                ],
                SoftCard(
                  padding: const EdgeInsets.all(24),
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  child: Column(
                    children: [
                      Icon(
                        Icons.bar_chart_rounded,
                        size: 52,
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No listening data in $periodLabel',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Play songs across your library to build offline stats and your Rewind recap.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          final topSongsList = summary.topSongs.map((s) => s.song).toList();
          final recentBuckets = summary.dailyActivity.length <= 10
              ? summary.dailyActivity
              : summary.dailyActivity
                  .sublist(summary.dailyActivity.length - 10);

          return CustomScrollView(
            slivers: [
              if (rewindPeriods.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: _RewindStripSection(
                      periods: rewindPeriods,
                      onTap: onOpenRewind,
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _HeroSummaryCard(
                    summary: summary,
                    periodLabel: periodLabel,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _InsightsRatioCard(summary: summary),
                ),
              ),
              if (recentBuckets.isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: _StatsSectionTitle(
                    icon: Icons.calendar_today_outlined,
                    title: 'Recent Daily Activity',
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: RepaintBoundary(
                      child: _DailyActivityCard(buckets: recentBuckets),
                    ),
                  ),
                ),
              ],
              if (summary.topArtists.isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: _StatsSectionTitle(
                    icon: Icons.person_outline,
                    title: 'Top Artists',
                  ),
                ),
                SliverFixedExtentList(
                  itemExtent: 68.0,
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final artist = summary.topArtists[index];
                      return _ArtistStatTile(
                        rank: index + 1,
                        stat: artist,
                      );
                    },
                    childCount: math.min(summary.topArtists.length, 10),
                  ),
                ),
              ],
              if (summary.topAlbums.isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: _StatsSectionTitle(
                    icon: Icons.album_outlined,
                    title: 'Top Albums',
                  ),
                ),
                SliverFixedExtentList(
                  itemExtent: 68.0,
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final album = summary.topAlbums[index];
                      return _AlbumStatTile(
                        rank: index + 1,
                        stat: album,
                      );
                    },
                    childCount: math.min(summary.topAlbums.length, 10),
                  ),
                ),
              ],
              if (summary.topSongs.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _StatsSectionTitle(
                    icon: PhosphorIconsRegular.trophy,
                    title: 'Top Tracks',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          onPressed: () =>
                              unawaited(onPlaySongs(topSongsList, 0)),
                          icon: const Icon(PhosphorIconsRegular.play, size: 16),
                          label: const Text('Play'),
                        ),
                        IconButton(
                          tooltip: 'Save as playlist',
                          onPressed: () =>
                              unawaited(onSavePlaylist(topSongsList)),
                          icon: const Icon(PhosphorIconsRegular.listPlus,
                              size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverFixedExtentList(
                  itemExtent: 72.0,
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final stat = summary.topSongs[index];
                      return _SongStatTile(
                        rank: index + 1,
                        stat: stat,
                        onTap: () =>
                            unawaited(onPlaySongs(topSongsList, index)),
                        onMore: () => onContextMenu(stat.song),
                      );
                    },
                    childCount: math.min(summary.topSongs.length, 25),
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          );
        },
      ),
    );
  }
}

class _HistoryTab extends ConsumerWidget {
  const _HistoryTab({
    required this.period,
    required this.onPlaySong,
    required this.onContextMenu,
  });

  final StatsPeriod period;
  final Future<void> Function(Song song) onPlaySong;
  final ValueChanged<Song> onContextMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(playbackHistoryProvider(period));

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(playbackHistoryProvider(period).notifier).refresh(),
      child: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ListView(
          children: [
            const SizedBox(height: 64),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(err.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => ref
                          .read(playbackHistoryProvider(period).notifier)
                          .refresh(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        data: (history) {
          if (history.entries.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(32),
              children: [
                Icon(
                  Icons.history_rounded,
                  size: 48,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant
                      .withValues(alpha: 0.6),
                ),
                const SizedBox(height: 12),
                Text(
                  'No play events recorded for this period yet.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            );
          }

          final hasFooter = history.hasMore || history.loadMoreError != null;
          final totalItems = history.entries.length + (hasFooter ? 1 : 0);

          return ListView.builder(
            itemExtent: 72.0,
            itemCount: totalItems,
            itemBuilder: (context, index) {
              if (index >= history.entries.length) {
                if (history.isLoadingMore) {
                  return const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  );
                }
                return Center(
                  child: TextButton.icon(
                    onPressed: () => unawaited(
                      ref
                          .read(playbackHistoryProvider(period).notifier)
                          .loadMore(),
                    ),
                    icon: const Icon(Icons.expand_more),
                    label: Text(
                      history.loadMoreError != null
                          ? 'Retry loading more'
                          : 'Load more (${history.totalCount - history.entries.length} remaining)',
                    ),
                  ),
                );
              }

              final entry = history.entries[index];
              return _HistoryEntryTile(
                entry: entry,
                onTap: () => unawaited(onPlaySong(entry.song)),
                onMore: () => onContextMenu(entry.song),
              );
            },
          );
        },
      ),
    );
  }
}

class _RewindStripSection extends StatelessWidget {
  const _RewindStripSection({
    required this.periods,
    required this.onTap,
  });

  final List<ListeningRewindPeriod> periods;
  final ValueChanged<ListeningRewindPeriod> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Dynamic Rewind',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: periods.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final period = periods[index];
              final palette = _rewindPalette(period);
              return SizedBox(
                width: 144,
                child: SoftCard(
                  color: palette.background,
                  borderRadius: NexoTokens.radiusMedium,
                  onTap: () => onTap(period),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _rewindBadge(period),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: palette.foreground,
                              height: 1.0,
                            ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _rewindTitle(period),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: palette.foreground,
                                  ),
                            ),
                          ),
                          Icon(
                            PhosphorIconsRegular.play,
                            size: 14,
                            color: palette.foreground,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  ({Color background, Color foreground}) _rewindPalette(
    ListeningRewindPeriod period,
  ) {
    switch (period) {
      case ListeningRewindPeriod.weeks:
        return (
          background: const Color(0xFF8EA6FF),
          foreground: const Color(0xFF13214A),
        );
      case ListeningRewindPeriod.quarter:
        return (
          background: const Color(0xFFFFCB2F),
          foreground: const Color(0xFF2B2205),
        );
      case ListeningRewindPeriod.halfYear:
        return (
          background: const Color(0xFFFFB4CB),
          foreground: const Color(0xFF4A0F2B),
        );
      case ListeningRewindPeriod.year:
        return (
          background: const Color(0xFFFF6A3D),
          foreground: const Color(0xFF2A0C04),
        );
    }
  }

  String _rewindBadge(ListeningRewindPeriod period) {
    switch (period) {
      case ListeningRewindPeriod.weeks:
        return '4W';
      case ListeningRewindPeriod.quarter:
        return '3M';
      case ListeningRewindPeriod.halfYear:
        return '6M';
      case ListeningRewindPeriod.year:
        return '${DateTime.now().year}';
    }
  }

  String _rewindTitle(ListeningRewindPeriod period) {
    switch (period) {
      case ListeningRewindPeriod.weeks:
        return 'Last 4 weeks';
      case ListeningRewindPeriod.quarter:
        return 'Last 3 months';
      case ListeningRewindPeriod.halfYear:
        return 'Last 6 months';
      case ListeningRewindPeriod.year:
        return 'Year Rewind';
    }
  }
}

class _HeroSummaryCard extends StatelessWidget {
  const _HeroSummaryCard({
    required this.summary,
    required this.periodLabel,
  });

  final ListeningSummary summary;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final change = summary.changePercent;

    return SoftCard(
      color: colors.primaryContainer,
      borderRadius: NexoTokens.radiusLarge,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                periodLabel.toUpperCase(),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onPrimaryContainer.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              if (change != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        change >= 0 ? Icons.trending_up : Icons.trending_down,
                        size: 14,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${change >= 0 ? '+' : ''}$change%',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _formatDurationLong(summary.totalDuration),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${summary.totalPlays} ${_plural(summary.totalPlays, 'play', 'plays')} · '
            '${summary.uniqueSongsCount} ${_plural(summary.uniqueSongsCount, 'track', 'tracks')} · '
            '${summary.uniqueArtistsCount} ${_plural(summary.uniqueArtistsCount, 'artist', 'artists')}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onPrimaryContainer.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsRatioCard extends StatelessWidget {
  const _InsightsRatioCard({required this.summary});

  final ListeningSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final peak = summary.peakDay;
    final favWeekday = summary.favoriteWeekday;

    final metrics = <({IconData icon, String label, String value})>[
      (
        icon: Icons.pie_chart_outline,
        label: 'Top artist ratio',
        value: '${summary.topArtistSharePercent.round()}%',
      ),
      (
        icon: Icons.donut_large_outlined,
        label: 'Top 5 tracks ratio',
        value: '${summary.topFiveSongsSharePercent.round()}%',
      ),
      (
        icon: Icons.local_fire_department_outlined,
        label: 'Longest streak',
        value:
            '${summary.longestStreakDays} ${_plural(summary.longestStreakDays, 'day', 'days')}',
      ),
      (
        icon: Icons.event_available_outlined,
        label: 'Active days',
        value: summary.windowDaysCount > 0
            ? '${summary.activeDaysCount}/${summary.windowDaysCount} (${summary.activeDaySharePercent}%)'
            : '${summary.activeDaysCount}',
      ),
      if (favWeekday != null)
        (
          icon: Icons.calendar_view_week_outlined,
          label: 'Favorite day',
          value: _weekdayName(favWeekday),
        ),
      if (peak != null)
        (
          icon: Icons.bolt_outlined,
          label: 'Peak day',
          value:
              '${_shortDate(peak.date)} (${_formatDurationShort(peak.totalDuration)})',
        ),
    ];

    return SoftCard(
      color: colors.surfaceContainerLow,
      borderRadius: NexoTokens.radiusMedium,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Listening Ratio & Habits',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final metric in metrics)
                SizedBox(
                  width: 152,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(metric.icon, size: 18, color: colors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              metric.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              metric.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyActivityCard extends StatelessWidget {
  const _DailyActivityCard({required this.buckets});

  final List<DailyListeningBucket> buckets;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final peakMs = buckets
        .map((b) => b.totalDuration.inMilliseconds)
        .fold<int>(0, math.max);

    return SoftCard(
      color: colors.surfaceContainerLow,
      borderRadius: NexoTokens.radiusMedium,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (final bucket in buckets)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 62,
                    child: Text(
                      _shortDate(bucket.date),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: peakMs <= 0
                            ? 0.0
                            : (bucket.totalDuration.inMilliseconds / peakMs)
                                .clamp(0.04, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: bucket.totalDuration.inMilliseconds == peakMs
                                ? colors.primary
                                : colors.secondary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 52,
                    child: Text(
                      _formatDurationShort(bucket.totalDuration),
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatsSectionTitle extends StatelessWidget {
  const _StatsSectionTitle({
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 12, 6),
      child: Row(
        children: [
          Icon(icon, size: 19, color: colors.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _ArtistStatTile extends StatelessWidget {
  const _ArtistStatTile({required this.rank, required this.stat});

  final int rank;
  final ArtistListeningStat stat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: _CoverThumbnail(
        coverPath: stat.coverArtPath,
        size: 44,
        shape: BoxShape.circle,
        fallbackIcon: Icons.person_outline,
      ),
      title: Text(
        stat.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${stat.playCount} ${_plural(stat.playCount, 'play', 'plays')} · '
        '${stat.uniqueTrackCount} ${_plural(stat.uniqueTrackCount, 'track', 'tracks')}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '#$rank',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            _formatDurationShort(stat.totalDuration),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AlbumStatTile extends StatelessWidget {
  const _AlbumStatTile({required this.rank, required this.stat});

  final int rank;
  final AlbumListeningStat stat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: _CoverThumbnail(
        coverPath: stat.coverArtPath,
        size: 44,
        borderRadius: 8,
        fallbackIcon: Icons.album_outlined,
      ),
      title: Text(
        stat.albumName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${stat.artistName} · ${stat.playCount} ${_plural(stat.playCount, 'play', 'plays')}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '#$rank',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            _formatDurationShort(stat.totalDuration),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SongStatTile extends StatelessWidget {
  const _SongStatTile({
    required this.rank,
    required this.stat,
    required this.onTap,
    required this.onMore,
  });

  final int rank;
  final SongListeningStat stat;
  final VoidCallback onTap;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading: _CoverThumbnail(
        coverPath: stat.song.coverArtPath,
        size: 48,
        borderRadius: 8,
        fallbackIcon: PhosphorIconsRegular.musicNotes,
      ),
      title: Text(
        stat.song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${stat.song.trackArtistId.value} · ${stat.playCount} ${_plural(stat.playCount, 'play', 'plays')} · ${_formatDurationShort(stat.totalDuration)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '#$rank',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, size: 20),
            onPressed: onMore,
          ),
        ],
      ),
    );
  }
}

class _HistoryEntryTile extends StatelessWidget {
  const _HistoryEntryTile({
    required this.entry,
    required this.onTap,
    required this.onMore,
  });

  final PlaybackHistoryEntry entry;
  final VoidCallback onTap;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final local = entry.playedAtUtc.toLocal();
    return ListTile(
      onTap: onTap,
      leading: _CoverThumbnail(
        coverPath: entry.song.coverArtPath,
        size: 48,
        borderRadius: 8,
        fallbackIcon: PhosphorIconsRegular.musicNotes,
      ),
      title: Text(
        entry.song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        '${entry.song.trackArtistId.value} · ${_formatTimestamp(local)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        icon: const Icon(Icons.more_vert, size: 20),
        onPressed: onMore,
      ),
    );
  }
}

class _CoverThumbnail extends StatelessWidget {
  const _CoverThumbnail({
    required this.coverPath,
    required this.size,
    required this.fallbackIcon,
    this.borderRadius = 0,
    this.shape = BoxShape.rectangle,
  });

  final String? coverPath;
  final double size;
  final IconData fallbackIcon;
  final double borderRadius;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cacheSize = (size * MediaQuery.devicePixelRatioOf(context)).round();

    Widget fallback() {
      return Container(
        width: size,
        height: size,
        color: colors.surfaceContainerHighest,
        child: Icon(
          fallbackIcon,
          size: size * 0.48,
          color: colors.onSurfaceVariant,
        ),
      );
    }

    final child = coverPath != null
        ? Image.file(
            File(coverPath!),
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: cacheSize,
            errorBuilder: (_, __, ___) => fallback(),
          )
        : fallback();

    if (shape == BoxShape.circle) {
      return ClipOval(child: child);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: child,
    );
  }
}

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String _shortDate(DateTime date) {
  return '${_monthNames[date.month - 1]} ${date.day}';
}

String _weekdayName(int weekday) {
  return _weekdayNames[(weekday - 1).clamp(0, 6)];
}

String _formatTimestamp(DateTime local) {
  final now = DateTime.now();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  final isToday = local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
  if (isToday) {
    return 'Today $hh:$mm';
  }
  return '${_shortDate(local)}, $hh:$mm';
}

String _formatDurationLong(Duration duration) {
  final totalSeconds = duration.inSeconds;
  if (totalSeconds < 60) {
    return '${totalSeconds}s';
  }
  final totalMinutes = (duration.inMilliseconds / 60000).round();
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) {
    return '$minutes min';
  }
  return '${hours}h ${minutes}m';
}

String _formatDurationShort(Duration duration) {
  final totalSeconds = duration.inSeconds;
  if (totalSeconds < 60) {
    return '${totalSeconds}s';
  }
  final totalMinutes = (duration.inMilliseconds / 60000).round();
  if (totalMinutes < 60) {
    return '${totalMinutes}m';
  }
  final hours = totalMinutes ~/ 60;
  final mins = totalMinutes % 60;
  return mins == 0 ? '${hours}h' : '${hours}h ${mins}m';
}

String _plural(int count, String singular, String plural) {
  return count == 1 ? singular : plural;
}

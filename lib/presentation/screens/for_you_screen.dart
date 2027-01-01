import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../domain/entities/listening_stats.dart';
import '../../domain/entities/queue_source.dart';
import '../../domain/entities/song.dart';
import '../providers/for_you_provider.dart';
import '../providers/listening_stats_providers.dart';
import '../providers/playback_providers.dart';
import '../theme/nexo_tokens.dart';
import '../widgets/soft_card.dart';
import '../widgets/song_context_menu.dart';
import 'listening_rewind_screen.dart';
import 'listening_statistics_screen.dart';
import 'settings_screen.dart';

class ForYouScreen extends ConsumerWidget {
  const ForYouScreen({super.key});

  Future<void> _refreshAll(WidgetRef ref) async {
    ref.invalidate(availableRewindPeriodsProvider);
    ref.invalidate(listeningSummaryProvider(const StatsPeriod.sevenDays()));
    await ref.read(forYouControllerProvider.notifier).refresh();
  }

  void _openStatistics(BuildContext context) {
    unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => const ListeningStatisticsScreen(),
        ),
      ),
    );
  }

  void _openSettings(BuildContext context) {
    unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => const SettingsScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(forYouControllerProvider);

    return Scaffold(
      body: state.when(
        data: (data) {
          if (data.isEmpty) {
            return _EmptyState(
              onRefresh: () => unawaited(_refreshAll(ref)),
              onOpenStatistics: () => _openStatistics(context),
              onOpenSettings: () => _openSettings(context),
            );
          }
          return RefreshIndicator(
            onRefresh: () => _refreshAll(ref),
            child: _ForYouContent(
              data: data,
              ref: ref,
              onOpenStatistics: () => _openStatistics(context),
              onOpenSettings: () => _openSettings(context),
            ),
          );
        },
        loading: () => const _ForYouSkeleton(),
        error: (error, stack) => _ErrorState(
          error: error,
          onRetry: () => unawaited(_refreshAll(ref)),
        ),
      ),
    );
  }
}

class _ForYouContent extends StatelessWidget {
  const _ForYouContent({
    required this.data,
    required this.ref,
    required this.onOpenStatistics,
    required this.onOpenSettings,
  });

  final ForYouData data;
  final WidgetRef ref;
  final VoidCallback onOpenStatistics;
  final VoidCallback onOpenSettings;

  Future<void> _playList(
    BuildContext context,
    List<Song> songs,
    int startIndex,
    QueueSource source,
  ) async {
    final error = await ref.read(playbackControllerProvider.notifier).playSongs(
          queueIdStr: 'for_you_queue',
          songs: songs,
          startIndex: startIndex,
          source: source,
        );
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  void _openContextMenu(BuildContext context, Song song) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => SongContextMenu(song: song),
      ),
    );
  }

  void _openRewind(BuildContext context, ListeningRewindPeriod period) {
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
    final theme = Theme.of(context);
    final playCountById = <int, int>{
      for (final stat in data.topTrackStats) stat.song.id.value: stat.playCount,
    };
    final rewindPeriods =
        ref.watch(availableRewindPeriodsProvider).valueOrNull ??
            const <ListeningRewindPeriod>[];
    final sevenDaySummary = ref
        .watch(listeningSummaryProvider(const StatsPeriod.sevenDays()))
        .valueOrNull;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          backgroundColor: Colors.transparent,
          actions: [
            IconButton(
              tooltip: 'Listening Statistics',
              icon: const Icon(Icons.bar_chart_rounded),
              onPressed: onOpenStatistics,
            ),
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(PhosphorIconsRegular.gear),
              onPressed: onOpenSettings,
            ),
          ],
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting(),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your musical oasis awaits.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (rewindPeriods.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _ForYouRewindStrip(
              periods: rewindPeriods,
              onTap: (period) => _openRewind(context, period),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
        ],
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _StatsOverviewBanner(
              summary: sevenDaySummary,
              onTap: onOpenStatistics,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        if (data.recentlyPlayed.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: 'Recently Played',
              icon: PhosphorIconsRegular.clockClockwise,
              onPlayAll: () => unawaited(
                _playList(
                  context,
                  data.recentlyPlayed,
                  0,
                  const ManualQueueSource(),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _HorizontalSongList(
              songs: data.recentlyPlayed,
              onTap: (index) => unawaited(
                _playList(
                  context,
                  data.recentlyPlayed,
                  index,
                  const ManualQueueSource(),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
        if (data.dailyMix.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: 'Your Daily Mix',
              icon: PhosphorIconsRegular.sparkle,
              onPlayAll: () => unawaited(
                _playList(
                  context,
                  data.dailyMix,
                  0,
                  const ManualQueueSource(),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _HorizontalSongList(
              songs: data.dailyMix,
              onTap: (index) => unawaited(
                _playList(
                  context,
                  data.dailyMix,
                  index,
                  const ManualQueueSource(),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
        if (data.topTracks.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: 'Your Top Tracks',
              icon: PhosphorIconsRegular.trophy,
              onPlayAll: () => unawaited(
                _playList(
                  context,
                  data.topTracks,
                  0,
                  const ManualQueueSource(),
                ),
              ),
            ),
          ),
          SliverFixedExtentList(
            itemExtent: 72.0,
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final song = data.topTracks[index];
                return _VerticalSongTile(
                  song: song,
                  rank: index + 1,
                  playCount: playCountById[song.id.value],
                  onTap: () => unawaited(
                    _playList(
                      context,
                      data.topTracks,
                      index,
                      const ManualQueueSource(),
                    ),
                  ),
                  onMore: () => _openContextMenu(context, song),
                );
              },
              childCount: data.topTracks.length,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ],
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning';
    }
    if (hour < 18) {
      return 'Good Afternoon';
    }
    return 'Good Evening';
  }
}

class _ForYouRewindStrip extends StatelessWidget {
  const _ForYouRewindStrip({
    required this.periods,
    required this.onTap,
  });

  final List<ListeningRewindPeriod> periods;
  final ValueChanged<ListeningRewindPeriod> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: periods.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final period = periods[index];
          final palette = _palette(period);
          return SizedBox(
            width: 138,
            child: SoftCard(
              color: palette.bg,
              borderRadius: NexoTokens.radiusMedium,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              onTap: () => onTap(period),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _badge(period),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: palette.fg,
                          height: 1.0,
                        ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _label(period),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: palette.fg,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                      Icon(
                        PhosphorIconsRegular.play,
                        size: 13,
                        color: palette.fg,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  ({Color bg, Color fg}) _palette(ListeningRewindPeriod period) {
    switch (period) {
      case ListeningRewindPeriod.weeks:
        return (bg: const Color(0xFF8EA6FF), fg: const Color(0xFF13214A));
      case ListeningRewindPeriod.quarter:
        return (bg: const Color(0xFFFFCB2F), fg: const Color(0xFF2B2205));
      case ListeningRewindPeriod.halfYear:
        return (bg: const Color(0xFFFFB4CB), fg: const Color(0xFF4A0F2B));
      case ListeningRewindPeriod.year:
        return (bg: const Color(0xFFFF6A3D), fg: const Color(0xFF2A0C04));
    }
  }

  String _badge(ListeningRewindPeriod period) {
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

  String _label(ListeningRewindPeriod period) {
    switch (period) {
      case ListeningRewindPeriod.weeks:
        return '4W Rewind';
      case ListeningRewindPeriod.quarter:
        return '3M Rewind';
      case ListeningRewindPeriod.halfYear:
        return '6M Rewind';
      case ListeningRewindPeriod.year:
        return 'Year Rewind';
    }
  }
}

class _StatsOverviewBanner extends StatelessWidget {
  const _StatsOverviewBanner({
    required this.summary,
    required this.onTap,
  });

  final ListeningSummary? summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasRecent = summary != null && !summary!.isEmpty;
    final topArtist = summary?.topArtists.firstOrNull;

    return SoftCard(
      color: colors.surfaceContainerLow,
      borderRadius: NexoTokens.radiusMedium,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.bar_chart_rounded,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Listening Statistics',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasRecent
                      ? '${_formatBannerDuration(summary!.totalDuration)} · '
                          '${summary!.totalPlays} ${summary!.totalPlays == 1 ? 'play' : 'plays'}'
                          '${topArtist != null ? ' · #1 ${topArtist.name}' : ''} (7D)'
                      : 'Explore your listening history, ratios & top charts',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: colors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  String _formatBannerDuration(Duration duration) {
    final minutes = (duration.inMilliseconds / 60000).round();
    if (minutes < 60) {
      return '${minutes}m';
    }
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    return rem == 0 ? '${hours}h' : '${hours}h ${rem}m';
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.icon,
    this.onPlayAll,
  });

  final String title;
  final IconData icon;
  final VoidCallback? onPlayAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          if (onPlayAll != null)
            TextButton.icon(
              onPressed: onPlayAll,
              icon: const Icon(PhosphorIconsRegular.play, size: 16),
              label: const Text('Play All'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }
}

class _HorizontalSongList extends StatelessWidget {
  const _HorizontalSongList({
    required this.songs,
    required this.onTap,
  });

  final List<Song> songs;
  final void Function(int index) onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: songs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final song = songs[index];
          return _SmallSongCard(
            song: song,
            onTap: () => onTap(index),
          );
        },
      ),
    );
  }
}

class _SmallSongCard extends StatelessWidget {
  const _SmallSongCard({
    required this.song,
    required this.onTap,
  });

  final Song song;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cacheSize = (100 * MediaQuery.devicePixelRatioOf(context)).round();

    Widget fallback() {
      return Icon(
        PhosphorIconsRegular.musicNotes,
        size: 32,
        color: theme.colorScheme.onSurfaceVariant,
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: theme.colorScheme.surfaceContainerHighest,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: song.coverArtPath != null
                      ? Image.file(
                          File(song.coverArtPath!),
                          fit: BoxFit.cover,
                          cacheWidth: cacheSize,
                          errorBuilder: (_, __, ___) => fallback(),
                        )
                      : fallback(),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              song.trackArtistId.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerticalSongTile extends StatelessWidget {
  const _VerticalSongTile({
    required this.song,
    required this.rank,
    this.playCount,
    required this.onTap,
    required this.onMore,
  });

  final Song song;
  final int rank;
  final int? playCount;
  final VoidCallback onTap;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cacheSize = (48 * MediaQuery.devicePixelRatioOf(context)).round();

    Widget fallback() {
      return Container(
        width: 48,
        height: 48,
        color: theme.colorScheme.surfaceContainerHighest,
        child: const Icon(PhosphorIconsRegular.musicNotes),
      );
    }

    final subtitleText = playCount != null && playCount! > 0
        ? '${song.trackArtistId.value} · $playCount ${playCount == 1 ? 'play' : 'plays'}'
        : song.trackArtistId.value;

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: song.coverArtPath != null
            ? Image.file(
                File(song.coverArtPath!),
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                cacheWidth: cacheSize,
                errorBuilder: (_, __, ___) => fallback(),
              )
            : fallback(),
      ),
      title: Text(
        song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style:
            theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        subtitleText,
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
      onTap: onTap,
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.onRefresh,
    required this.onOpenStatistics,
    required this.onOpenSettings,
  });

  final VoidCallback onRefresh;
  final VoidCallback onOpenStatistics;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          backgroundColor: Colors.transparent,
          actions: [
            IconButton(
              tooltip: 'Listening Statistics',
              icon: const Icon(Icons.bar_chart_rounded),
              onPressed: onOpenStatistics,
            ),
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(PhosphorIconsRegular.gear),
              onPressed: onOpenSettings,
            ),
          ],
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsRegular.heartStraight,
                    size: 64,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Start building your musical footprint!',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Listen to songs and like your favorites to see your personal mixes here.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: onRefresh,
                    icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
                    label: const Text('Refresh'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              PhosphorIconsRegular.warning,
              size: 48,
              color: Colors.orange,
            ),
            const SizedBox(height: 16),
            const Text(
              'Something went wrong',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ForYouSkeleton extends StatelessWidget {
  const _ForYouSkeleton();

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 200,
                  height: 24,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
                const SizedBox(height: 8),
                Container(
                  width: 120,
                  height: 16,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 16,
              width: 100,
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: List.generate(5, (index) {
                return Container(
                  width: 100,
                  height: 140,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}

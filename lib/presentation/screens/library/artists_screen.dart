import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../domain/entities/library_aggregates.dart';
import '../../../domain/entities/queue_source.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/entities/song_sort_option.dart';
import '../../../domain/usecases/library_group_usecases.dart'
    show MultiArtistRole;
import '../../../domain/value_objects/artist_id.dart';
import '../../controllers/song_selection_controller.dart';
import '../../providers/grouped_library_providers.dart';
import '../../providers/playback_providers.dart';
import '../../widgets/alphabetical_scroll_view.dart';
import '../../widgets/multi_selection_bar.dart';
import '../../widgets/soft_card.dart';

const double _artistRowExtent = 92.0;

String _pluralize(int count, String singular, String plural) {
  return count == 1 ? '1 $singular' : '$count $plural';
}

class ArtistsScreen extends ConsumerStatefulWidget {
  const ArtistsScreen({super.key});

  @override
  ConsumerState<ArtistsScreen> createState() => _ArtistsScreenState();
}

class _ArtistsScreenState extends ConsumerState<ArtistsScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final artistsAsync = ref.watch(artistsProvider);
    final sortConfig = ref.watch(artistSortProvider);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                children: [
                  Text(
                    'Artists',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      sortConfig.isAscending
                          ? PhosphorIconsRegular.sortAscending
                          : PhosphorIconsRegular.sortDescending,
                    ),
                    tooltip: 'Toggle Order',
                    onPressed: () {
                      ref.read(artistSortProvider.notifier).state = sortConfig
                          .copyWith(isAscending: !sortConfig.isAscending);
                    },
                  ),
                  PopupMenuButton<ArtistSortOption>(
                    initialValue: sortConfig.option,
                    tooltip: 'Sort by',
                    icon: const Icon(PhosphorIconsRegular.arrowsDownUp),
                    onSelected: (option) => ref
                        .read(artistSortProvider.notifier)
                        .state = sortConfig.copyWith(option: option),
                    itemBuilder: (context) => [
                      for (final option in ArtistSortOption.values)
                        PopupMenuItem(
                          value: option,
                          child: Text('Sort by ${option.name}'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: artistsAsync.when(
                data: (artists) {
                  if (artists.isEmpty) {
                    return const Center(child: Text('No artists found.'));
                  }

                  final list = ListView.builder(
                    controller: _scrollController,
                    itemExtent: _artistRowExtent,
                    itemCount: artists.length,
                    itemBuilder: (context, index) {
                      final artist = artists[index];
                      return SoftCard(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        onTap: () => unawaited(
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ArtistDetailScreen(artist: artist),
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          children: [
                            _ArtistAvatar(
                              name: artist.name,
                              coverArtPath: artist.coverArtPath,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    artist.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Text(
                                        _pluralize(
                                          artist.songCount,
                                          'song',
                                          'songs',
                                        ),
                                        style: theme.textTheme.bodySmall,
                                      ),
                                      if (artist.albumCount > 0) ...[
                                        Text(
                                          ' • ',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                        Text(
                                          _pluralize(
                                            artist.albumCount,
                                            'album',
                                            'albums',
                                          ),
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                      if (artist.collaborationCount > 0) ...[
                                        Text(
                                          ' • ',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                        Text(
                                          _pluralize(
                                            artist.collaborationCount,
                                            'collab',
                                            'collabs',
                                          ),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme.colorScheme.primary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              PhosphorIconsRegular.caretRight,
                              size: 16,
                            ),
                          ],
                        ),
                      );
                    },
                  );

                  return AlphabeticalScrollView(
                    controller: _scrollController,
                    itemCount: artists.length,
                    itemExtent: _artistRowExtent,
                    version: sortConfig,
                    labelBuilder: (index) {
                      final artist = artists[index];
                      return switch (sortConfig.option) {
                        ArtistSortOption.name => artist.name,
                        ArtistSortOption.songCount => '${artist.songCount}',
                        ArtistSortOption.albumCount => '${artist.albumCount}',
                      };
                    },
                    child: list,
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) => Center(child: Text('Error: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArtistAvatar extends StatelessWidget {
  const _ArtistAvatar({required this.name, this.coverArtPath});

  final String name;
  final String? coverArtPath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cacheAvatarSize =
        (56 * MediaQuery.devicePixelRatioOf(context)).round();

    Widget fallback() {
      return Container(
        width: 56,
        height: 56,
        color: theme.colorScheme.primaryContainer,
        alignment: Alignment.center,
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
      );
    }

    return ClipOval(
      child: SizedBox(
        width: 56,
        height: 56,
        child: coverArtPath != null
            ? Image.file(
                File(coverArtPath!),
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                cacheWidth: cacheAvatarSize,
                errorBuilder: (_, __, ___) => fallback(),
              )
            : fallback(),
      ),
    );
  }
}

class ArtistDetailScreen extends ConsumerStatefulWidget {
  const ArtistDetailScreen({super.key, required this.artist});

  final Artist artist;

  @override
  ConsumerState<ArtistDetailScreen> createState() => _ArtistDetailScreenState();
}

class _ArtistDetailScreenState extends ConsumerState<ArtistDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  final SongSelectionController _selection = SongSelectionController();

  @override
  void dispose() {
    _scrollController.dispose();
    _selection.dispose();
    super.dispose();
  }

  Future<void> _playArtistRole({
    required String queueIdPrefix,
    required MultiArtistRole role,
    Song? targetSong,
    bool openAsNewTab = false,
  }) async {
    final getSongs = ref.read(getSongsByMultiArtistUseCaseProvider);
    final result = await getSongs((
      artistName: widget.artist.name,
      role: role,
      sortOption: SongSortOption.title,
      isAscending: true,
    ));

    if (!mounted) {
      return;
    }

    final fullList = result.valueOrNull;
    final List<Song> queue;
    if (fullList != null && fullList.isNotEmpty) {
      queue = fullList;
    } else if (targetSong != null) {
      queue = <Song>[targetSong];
    } else {
      return;
    }

    final startIndex =
        targetSong == null ? 0 : queue.indexWhere((s) => s.id == targetSong.id);

    final queueIdStr = openAsNewTab
        ? '${queueIdPrefix}_${widget.artist.name}_${DateTime.now().millisecondsSinceEpoch}'
        : '${queueIdPrefix}_${widget.artist.name}';

    final error = await ref.read(playbackControllerProvider.notifier).playSongs(
          queueIdStr: queueIdStr,
          songs: queue,
          startIndex: startIndex < 0 ? 0 : startIndex,
          source: ArtistQueueSource(
            artistId: ArtistId(widget.artist.name),
            artistName: widget.artist.name,
          ),
          openAsNewTab: openAsNewTab,
        );

    if (!mounted) {
      return;
    }

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    } else if (openAsNewTab) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Opened in new tab')),
      );
    }
  }

  Song? _combinedSongAt(
    int globalIndex,
    GroupedSongsWindowState mainState,
    GroupedSongsWindowState collabState,
  ) {
    if (globalIndex < mainState.totalCount) {
      return mainState.songAt(globalIndex);
    }
    return collabState.songAt(globalIndex - mainState.totalCount);
  }

  void _selectLoadedSongs(
    GroupedSongsWindowState mainState,
    GroupedSongsWindowState collabState,
  ) {
    final loaded = <Song>[];
    for (var i = 0; i < mainState.totalCount; i++) {
      final song = mainState.songAt(i);
      if (song != null) {
        loaded.add(song);
      }
    }
    for (var i = 0; i < collabState.totalCount; i++) {
      final song = collabState.songAt(i);
      if (song != null) {
        loaded.add(song);
      }
    }
    _selection.selectAll(loaded);
  }

  @override
  Widget build(BuildContext context) {
    final mainQuery = (
      artistName: widget.artist.name,
      role: MultiArtistRole.main,
    );
    final collabQuery = (
      artistName: widget.artist.name,
      role: MultiArtistRole.collaboration,
    );
    final mainState = ref.watch(multiArtistSongsProvider(mainQuery));
    final collabState = ref.watch(multiArtistSongsProvider(collabQuery));

    final theme = Theme.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final headerLogicalWidth =
        MediaQuery.sizeOf(context).width.clamp(240.0, 480.0);
    final cacheHeaderSize = (headerLogicalWidth * dpr).round();

    if (mainState.isInitialLoading || collabState.isInitialLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final initialError = mainState.initialError ?? collabState.initialError;
    if (initialError != null &&
        mainState.totalCount == 0 &&
        collabState.totalCount == 0) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Error: ${initialError.message}'),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    ref
                        .read(multiArtistSongsProvider(mainQuery).notifier)
                        .retryInitialLoad();
                    ref
                        .read(multiArtistSongsProvider(collabQuery).notifier)
                        .retryInitialLoad();
                  },
                  icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (mainState.totalCount == 0 && collabState.totalCount == 0) {
      return const Scaffold(
        body: Center(child: Text('No songs found.')),
      );
    }

    final totalCombinedCount = mainState.totalCount + collabState.totalCount;
    final summaryParts = <String>[
      _pluralize(widget.artist.songCount, 'song', 'songs'),
      _pluralize(widget.artist.albumCount, 'album', 'albums'),
      _pluralize(widget.artist.collaborationCount, 'collab', 'collabs'),
    ];
    final artistSource = ArtistQueueSource(
      artistId: ArtistId(widget.artist.name),
      artistName: widget.artist.name,
    );

    return MultiSelectionShortcuts(
      controller: _selection,
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: Scrollbar(
                controller: _scrollController,
                interactive: true,
                thickness: 8,
                radius: const Radius.circular(4),
                child: CustomScrollView(
                  controller: _scrollController,
                  slivers: [
                    SliverAppBar(
                      expandedHeight: 250.0,
                      pinned: true,
                      stretch: true,
                      backgroundColor: theme.colorScheme.surface,
                      leading: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: CircleAvatar(
                          backgroundColor:
                              theme.colorScheme.surface.withValues(alpha: 0.6),
                          child: const BackButton(),
                        ),
                      ),
                      flexibleSpace: FlexibleSpaceBar(
                        titlePadding: const EdgeInsets.only(
                          left: 64,
                          right: 16,
                          bottom: 16,
                        ),
                        title: Text(
                          widget.artist.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                            shadows: [
                              Shadow(
                                color: theme.colorScheme.surface,
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        background: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (widget.artist.coverArtPath != null)
                              Image.file(
                                File(widget.artist.coverArtPath!),
                                fit: BoxFit.cover,
                                cacheWidth: cacheHeaderSize,
                                errorBuilder: (_, __, ___) =>
                                    _ArtistHeaderFallback(theme: theme),
                              )
                            else
                              _ArtistHeaderFallback(theme: theme),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    theme.colorScheme.surface
                                        .withValues(alpha: 0.2),
                                    theme.colorScheme.surface,
                                  ],
                                  stops: const [0.5, 0.8, 1.0],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              summaryParts.join(' • '),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () => unawaited(
                                      _playArtistRole(
                                        queueIdPrefix: 'artist',
                                        role: MultiArtistRole.all,
                                      ),
                                    ),
                                    icon: const Icon(PhosphorIconsFill.play),
                                    label: const Text('Play All'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filledTonal(
                                  onPressed: () => unawaited(
                                    _playArtistRole(
                                      queueIdPrefix: 'artist',
                                      role: MultiArtistRole.all,
                                      openAsNewTab: true,
                                    ),
                                  ),
                                  icon: const Icon(
                                      PhosphorIconsRegular.plusSquare),
                                  tooltip: 'Play in new tab',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (mainState.totalCount > 0) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Text(
                            'As main artist',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                      SliverFixedExtentList(
                        itemExtent: 72.0,
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final song = mainState.songAt(index);
                            if (song == null) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) {
                                  return;
                                }
                                ref
                                    .read(
                                      multiArtistSongsProvider(mainQuery)
                                          .notifier,
                                    )
                                    .loadPage(index ~/ kGroupedSongsPageSize);
                              });
                              return const _ArtistSongPlaceholder();
                            }
                            return ListenableBuilder(
                              listenable: _selection,
                              builder: (context, _) {
                                final isSelected =
                                    _selection.isSelected(song.id.value);
                                return _SongTile(
                                  song: song,
                                  isSelected: isSelected,
                                  selectionActive: _selection.isActive,
                                  onTap: () {
                                    final consumed = _selection.handleTap(
                                      song,
                                      index,
                                      songAt: (i) => _combinedSongAt(
                                        i,
                                        mainState,
                                        collabState,
                                      ),
                                      totalCount: totalCombinedCount,
                                    );
                                    if (!consumed) {
                                      unawaited(
                                        _playArtistRole(
                                          queueIdPrefix: 'artist_main',
                                          role: MultiArtistRole.main,
                                          targetSong: song,
                                        ),
                                      );
                                    }
                                  },
                                  onLongPress: () =>
                                      _selection.handleLongPress(song, index),
                                );
                              },
                            );
                          },
                          childCount: mainState.totalCount,
                        ),
                      ),
                    ],
                    if (collabState.totalCount > 0) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                          child: Text(
                            'Collaborations',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                      SliverFixedExtentList(
                        itemExtent: 72.0,
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final song = collabState.songAt(index);
                            if (song == null) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) {
                                  return;
                                }
                                ref
                                    .read(
                                      multiArtistSongsProvider(collabQuery)
                                          .notifier,
                                    )
                                    .loadPage(index ~/ kGroupedSongsPageSize);
                              });
                              return const _ArtistSongPlaceholder();
                            }
                            final globalIndex = mainState.totalCount + index;
                            return ListenableBuilder(
                              listenable: _selection,
                              builder: (context, _) {
                                final isSelected =
                                    _selection.isSelected(song.id.value);
                                return _SongTile(
                                  song: song,
                                  isSelected: isSelected,
                                  selectionActive: _selection.isActive,
                                  onTap: () {
                                    final consumed = _selection.handleTap(
                                      song,
                                      globalIndex,
                                      songAt: (i) => _combinedSongAt(
                                        i,
                                        mainState,
                                        collabState,
                                      ),
                                      totalCount: totalCombinedCount,
                                    );
                                    if (!consumed) {
                                      unawaited(
                                        _playArtistRole(
                                          queueIdPrefix: 'artist_collab',
                                          role: MultiArtistRole.collaboration,
                                          targetSong: song,
                                        ),
                                      );
                                    }
                                  },
                                  onLongPress: () => _selection.handleLongPress(
                                    song,
                                    globalIndex,
                                  ),
                                );
                              },
                            );
                          },
                          childCount: collabState.totalCount,
                        ),
                      ),
                    ],
                    const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  ],
                ),
              ),
            ),
            MultiSelectionBar(
              controller: _selection,
              selectAllLabel: 'Select loaded',
              onSelectAll: () => _selectLoadedSongs(mainState, collabState),
              queueSource: artistSource,
              queueIdPrefix: 'artist_${widget.artist.name}',
            ),
          ],
        ),
      ),
    );
  }
}

class _ArtistHeaderFallback extends StatelessWidget {
  const _ArtistHeaderFallback({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Icon(
        PhosphorIconsRegular.user,
        size: 100,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _SongTile extends StatelessWidget {
  const _SongTile({
    required this.song,
    required this.isSelected,
    required this.selectionActive,
    required this.onTap,
    required this.onLongPress,
  });

  final Song song;
  final bool isSelected;
  final bool selectionActive;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cacheSongItemSize =
        (48 * MediaQuery.devicePixelRatioOf(context)).round();

    Widget fallback() {
      return Container(
        width: 48,
        height: 48,
        color: theme.colorScheme.surfaceContainerHighest,
        child: const Icon(PhosphorIconsRegular.musicNotes, size: 20),
      );
    }

    final art = ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: song.coverArtPath != null
          ? Image.file(
              File(song.coverArtPath!),
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              cacheWidth: cacheSongItemSize,
              errorBuilder: (_, __, ___) => fallback(),
            )
          : fallback(),
    );

    return ListTile(
      selected: isSelected,
      selectedTileColor:
          theme.colorScheme.primaryContainer.withValues(alpha: 0.28),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: SelectableSongLeading(
        isSelected: isSelected,
        selectionActive: selectionActive,
        child: art,
      ),
      title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        song.trackArtistId.value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}

class _ArtistSongPlaceholder extends StatelessWidget {
  const _ArtistSongPlaceholder();

  @override
  Widget build(BuildContext context) {
    final baseColor = Theme.of(context)
        .colorScheme
        .surfaceContainerHighest
        .withValues(alpha: 0.5);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: baseColor,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  height: 12,
                  width: 180,
                  decoration: BoxDecoration(
                    color: baseColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 10,
                  width: 120,
                  decoration: BoxDecoration(
                    color: baseColor,
                    borderRadius: BorderRadius.circular(4),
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

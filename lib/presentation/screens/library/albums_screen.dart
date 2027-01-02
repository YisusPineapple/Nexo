import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../domain/entities/library_aggregates.dart';
import '../../../domain/entities/queue_source.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/value_objects/album_id.dart';
import '../../controllers/song_selection_controller.dart';
import '../../providers/grouped_library_providers.dart';
import '../../providers/playback_providers.dart';
import '../../widgets/alphabetical_scroll_view.dart';
import '../../widgets/multi_selection_bar.dart';
import '../../widgets/soft_card.dart';

class AlbumsScreen extends ConsumerStatefulWidget {
  const AlbumsScreen({super.key});

  @override
  ConsumerState<AlbumsScreen> createState() => _AlbumsScreenState();
}

class _AlbumsScreenState extends ConsumerState<AlbumsScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final albumsAsync = ref.watch(albumsProvider);
    final sortConfig = ref.watch(albumSortProvider);
    final theme = Theme.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final screenWidth = MediaQuery.sizeOf(context).width;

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
                    'Albums',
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
                      ref.read(albumSortProvider.notifier).state = sortConfig
                          .copyWith(isAscending: !sortConfig.isAscending);
                    },
                  ),
                  PopupMenuButton<AlbumSortOption>(
                    initialValue: sortConfig.option,
                    tooltip: 'Sort by',
                    icon: const Icon(PhosphorIconsRegular.arrowsDownUp),
                    onSelected: (option) => ref
                        .read(albumSortProvider.notifier)
                        .state = sortConfig.copyWith(option: option),
                    itemBuilder: (context) => [
                      for (final option in AlbumSortOption.values)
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
              child: albumsAsync.when(
                data: (albums) {
                  if (albums.isEmpty) {
                    return const Center(child: Text('No albums found.'));
                  }

                  final crossAxisCount =
                      (screenWidth / 160).floor().clamp(2, 10);
                  final availableWidth =
                      screenWidth - 32 - ((crossAxisCount - 1) * 16);
                  final itemWidth = availableWidth / crossAxisCount;
                  final itemHeight = (itemWidth / 0.65) + 16;
                  final cacheGridSize =
                      (itemWidth.clamp(120.0, 240.0) * dpr).round();

                  return AlphabeticalScrollView(
                    controller: _scrollController,
                    itemCount: albums.length,
                    itemExtent: itemHeight,
                    crossAxisCount: crossAxisCount,
                    version: sortConfig,
                    labelBuilder: (index) {
                      final album = albums[index];
                      return switch (sortConfig.option) {
                        AlbumSortOption.name => album.name,
                        AlbumSortOption.artist => album.artist,
                        AlbumSortOption.songCount => '${album.songCount}',
                      };
                    },
                    child: GridView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.65,
                      ),
                      itemCount: albums.length,
                      itemBuilder: (context, index) {
                        final album = albums[index];
                        return SoftCard(
                          onTap: () => unawaited(
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AlbumDetailScreen(album: album),
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AspectRatio(
                                aspectRatio: 1,
                                child: Container(
                                  color:
                                      theme.colorScheme.surfaceContainerHighest,
                                  child: album.coverArtPath != null
                                      ? Image.file(
                                          File(album.coverArtPath!),
                                          fit: BoxFit.cover,
                                          cacheWidth: cacheGridSize,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(
                                            PhosphorIconsRegular.disc,
                                            size: 48,
                                          ),
                                        )
                                      : const Icon(
                                          PhosphorIconsRegular.disc,
                                          size: 48,
                                        ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      album.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      album.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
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

class AlbumDetailScreen extends ConsumerStatefulWidget {
  const AlbumDetailScreen({super.key, required this.album});

  final Album album;

  @override
  ConsumerState<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends ConsumerState<AlbumDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  final SongSelectionController _selection = SongSelectionController();

  @override
  void dispose() {
    _scrollController.dispose();
    _selection.dispose();
    super.dispose();
  }

  Future<void> _playAlbumSongs(List<Song> songs, int startIndex) async {
    if (songs.isEmpty) {
      return;
    }
    final error = await ref.read(playbackControllerProvider.notifier).playSongs(
          queueIdStr: 'album_${widget.album.id}',
          songs: songs,
          startIndex: startIndex,
          source: AlbumQueueSource(
            albumId: AlbumId(widget.album.id),
            albumName: widget.album.name,
          ),
        );
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final songsAsync = ref.watch(albumSongsProvider(widget.album.id));
    final theme = Theme.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final headerLogicalWidth =
        MediaQuery.sizeOf(context).width.clamp(240.0, 480.0);
    final cacheHeaderSize = (headerLogicalWidth * dpr).round();
    final songCountLabel = widget.album.songCount == 1
        ? '1 song'
        : '${widget.album.songCount} songs';
    final albumSource = AlbumQueueSource(
      albumId: AlbumId(widget.album.id),
      albumName: widget.album.name,
    );

    return MultiSelectionShortcuts(
      controller: _selection,
      child: Scaffold(
        body: songsAsync.when(
          data: (songs) {
            return Column(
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
                          expandedHeight: 300.0,
                          pinned: true,
                          stretch: true,
                          backgroundColor: theme.colorScheme.surface,
                          leading: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: CircleAvatar(
                              backgroundColor: theme.colorScheme.surface
                                  .withValues(alpha: 0.6),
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
                              widget.album.name,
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
                                if (widget.album.coverArtPath != null)
                                  Image.file(
                                    File(widget.album.coverArtPath!),
                                    fit: BoxFit.cover,
                                    cacheWidth: cacheHeaderSize,
                                    errorBuilder: (_, __, ___) =>
                                        _AlbumHeaderFallback(theme: theme),
                                  )
                                else
                                  _AlbumHeaderFallback(theme: theme),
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
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.album.artist,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        songCountLabel,
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                FloatingActionButton(
                                  onPressed: () =>
                                      unawaited(_playAlbumSongs(songs, 0)),
                                  elevation: 0,
                                  child: const Icon(PhosphorIconsFill.play),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverFixedExtentList(
                          itemExtent: 72.0,
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final song = songs[index];
                              return ListenableBuilder(
                                listenable: _selection,
                                builder: (context, _) {
                                  final isSelected =
                                      _selection.isSelected(song.id.value);
                                  final selectionActive = _selection.isActive;
                                  final colors = theme.colorScheme;
                                  return ListTile(
                                    selected: isSelected,
                                    selectedTileColor: colors.primaryContainer
                                        .withValues(alpha: 0.28),
                                    leading: SizedBox(
                                      width: 32,
                                      child: Center(
                                        child: selectionActive
                                            ? Container(
                                                width: 24,
                                                height: 24,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: isSelected
                                                      ? colors.primary
                                                      : Colors.transparent,
                                                  border: Border.all(
                                                    color: isSelected
                                                        ? colors.primary
                                                        : colors.outline,
                                                    width: 1.5,
                                                  ),
                                                ),
                                                child: isSelected
                                                    ? Icon(
                                                        Icons.check_rounded,
                                                        size: 16,
                                                        color: colors.onPrimary,
                                                      )
                                                    : null,
                                              )
                                            : Text(
                                                song.trackNumber?.toString() ??
                                                    '-',
                                                style: theme
                                                    .textTheme.bodyMedium
                                                    ?.copyWith(
                                                  color:
                                                      colors.onSurfaceVariant,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                      ),
                                    ),
                                    title: Text(
                                      song.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      song.trackArtistId.value,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: () {
                                      final consumed = _selection.handleTap(
                                        song,
                                        index,
                                        songAt: (i) =>
                                            (i >= 0 && i < songs.length)
                                                ? songs[i]
                                                : null,
                                        totalCount: songs.length,
                                      );
                                      if (!consumed) {
                                        unawaited(
                                          _playAlbumSongs(songs, index),
                                        );
                                      }
                                    },
                                    onLongPress: () =>
                                        _selection.handleLongPress(song, index),
                                  );
                                },
                              );
                            },
                            childCount: songs.length,
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 32)),
                      ],
                    ),
                  ),
                ),
                MultiSelectionBar(
                  controller: _selection,
                  onSelectAll: () => _selection.selectAll(songs),
                  queueSource: albumSource,
                  queueIdPrefix: 'album_${widget.album.id}',
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Center(child: Text('Error: $e')),
        ),
      ),
    );
  }
}

class _AlbumHeaderFallback extends StatelessWidget {
  const _AlbumHeaderFallback({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Icon(
        PhosphorIconsRegular.disc,
        size: 100,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../domain/entities/library_aggregates.dart';
import '../../../domain/entities/queue_source.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/entities/song_sort_option.dart';
import '../../controllers/song_selection_controller.dart';
import '../../providers/grouped_library_providers.dart';
import '../../providers/playback_providers.dart';
import '../../widgets/alphabetical_scroll_view.dart';
import '../../widgets/multi_selection_bar.dart';
import '../../widgets/soft_card.dart';

const double _genreCardHeight = 88.0;
const double _genreGridSpacing = 16.0;

class GenresScreen extends ConsumerStatefulWidget {
  const GenresScreen({super.key});

  @override
  ConsumerState<GenresScreen> createState() => _GenresScreenState();
}

class _GenresScreenState extends ConsumerState<GenresScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final genresAsync = ref.watch(genresProvider);
    final theme = Theme.of(context);

    return genresAsync.when(
      data: (genres) {
        if (genres.isEmpty) {
          return const Center(child: Text('No genres found.'));
        }

        final screenWidth = MediaQuery.sizeOf(context).width;
        final crossAxisCount = (screenWidth / 190).floor().clamp(2, 6);

        return AlphabeticalScrollView(
          controller: _scrollController,
          itemCount: genres.length,
          itemExtent: _genreCardHeight + _genreGridSpacing,
          crossAxisCount: crossAxisCount,
          labelBuilder: (index) => genres[index].name,
          child: GridView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: _genreGridSpacing,
              mainAxisSpacing: _genreGridSpacing,
              mainAxisExtent: _genreCardHeight,
            ),
            itemCount: genres.length,
            itemBuilder: (context, index) {
              final genre = genres[index];
              final countLabel =
                  genre.songCount == 1 ? '1 song' : '${genre.songCount} songs';
              return SoftCard(
                onTap: () {
                  unawaited(
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => GenreDetailScreen(genre: genre),
                      ),
                    ),
                  );
                },
                color:
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      genre.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      countLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer
                            .withValues(alpha: 0.8),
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
    );
  }
}

class GenreDetailScreen extends ConsumerStatefulWidget {
  const GenreDetailScreen({super.key, required this.genre});

  final Genre genre;

  @override
  ConsumerState<GenreDetailScreen> createState() => _GenreDetailScreenState();
}

class _GenreDetailScreenState extends ConsumerState<GenreDetailScreen> {
  final SongSelectionController _selection = SongSelectionController();

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  Future<void> _playFromRow(Song song) async {
    final getSongs = ref.read(getSongsByGenreUseCaseProvider);
    final result = await getSongs((
      genre: widget.genre.name,
      sortOption: SongSortOption.title,
      isAscending: true,
    ));

    if (!mounted) {
      return;
    }

    final fullList = result.valueOrNull ?? <Song>[song];
    final queue = fullList.isEmpty ? <Song>[song] : fullList;
    final indexInFull = queue.indexWhere((s) => s.id == song.id);

    final error = await ref.read(playbackControllerProvider.notifier).playSongs(
          queueIdStr: 'genre_${widget.genre.name}',
          songs: queue,
          startIndex: indexInFull < 0 ? 0 : indexInFull,
          source: GenreQueueSource(genreName: widget.genre.name),
        );
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  void _selectLoadedSongs(GroupedSongsWindowState state) {
    final loaded = <Song>[];
    for (var i = 0; i < state.totalCount; i++) {
      final song = state.songAt(i);
      if (song != null) {
        loaded.add(song);
      }
    }
    _selection.selectAll(loaded);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(genreSongsProvider(widget.genre.name));

    return MultiSelectionShortcuts(
      controller: _selection,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.genre.name)),
        body: Column(
          children: [
            Expanded(child: _buildBody(state)),
            MultiSelectionBar(
              controller: _selection,
              selectAllLabel: 'Select loaded',
              onSelectAll: () => _selectLoadedSongs(state),
              queueSource: GenreQueueSource(genreName: widget.genre.name),
              queueIdPrefix: 'genre_${widget.genre.name}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(GroupedSongsWindowState state) {
    if (state.isInitialLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.initialError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Error: ${state.initialError!.message}'),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => ref
                    .read(genreSongsProvider(widget.genre.name).notifier)
                    .retryInitialLoad(),
                icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.totalCount == 0) {
      return const Center(child: Text('No songs found.'));
    }

    final theme = Theme.of(context);

    return ListView.builder(
      itemExtent: 72.0,
      itemCount: state.totalCount,
      itemBuilder: (context, index) {
        final song = state.songAt(index);
        if (song == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) {
              return;
            }
            ref
                .read(genreSongsProvider(widget.genre.name).notifier)
                .loadPage(index ~/ kGroupedSongsPageSize);
          });
          return const _GenreSongPlaceholder();
        }

        return ListenableBuilder(
          listenable: _selection,
          builder: (context, _) {
            final isSelected = _selection.isSelected(song.id.value);
            return ListTile(
              selected: isSelected,
              selectedTileColor:
                  theme.colorScheme.primaryContainer.withValues(alpha: 0.28),
              leading: _selection.isActive
                  ? SelectableSongLeading(
                      isSelected: isSelected,
                      selectionActive: true,
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                      ),
                    )
                  : null,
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
                  songAt: state.songAt,
                  totalCount: state.totalCount,
                );
                if (!consumed) {
                  unawaited(_playFromRow(song));
                }
              },
              onLongPress: () => _selection.handleLongPress(song, index),
            );
          },
        );
      },
    );
  }
}

class _GenreSongPlaceholder extends StatelessWidget {
  const _GenreSongPlaceholder();

  @override
  Widget build(BuildContext context) {
    final baseColor = Theme.of(context)
        .colorScheme
        .surfaceContainerHighest
        .withValues(alpha: 0.5);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
    );
  }
}

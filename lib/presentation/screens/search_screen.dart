import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/utils/artist_splitter.dart';
import '../../domain/entities/library_aggregates.dart';
import '../../domain/entities/queue_source.dart';
import '../../domain/entities/song.dart';
import '../controllers/song_selection_controller.dart';
import '../providers/library_providers.dart';
import '../providers/playback_providers.dart';
import '../widgets/multi_selection_bar.dart';
import '../widgets/song_context_menu.dart';
import 'library/albums_screen.dart';
import 'library/artists_screen.dart';

const double _searchSongItemExtent = 72.0;

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _searchController;
  final SongSelectionController _selection = SongSelectionController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(globalSearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _selection.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _selection.clear();
      ref.read(globalSearchQueryProvider.notifier).state = value;
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    _selection.clear();
    ref.read(globalSearchQueryProvider.notifier).state = '';
  }

  List<String> _resolveDisplayArtists(List<String> rawArtists, String query) {
    final normalizedQuery = query.trim().toLowerCase();
    final seen = <String>{};
    final result = <String>[];

    for (final raw in rawArtists) {
      final parts = splitArtists(raw);
      final candidates = parts.isEmpty ? [raw] : parts;
      final matchingParts = normalizedQuery.isEmpty
          ? candidates
          : candidates
              .where((p) => p.toLowerCase().contains(normalizedQuery))
              .toList();
      final chosen = matchingParts.isNotEmpty ? matchingParts : candidates;

      for (final name in chosen) {
        final key = normalizeArtist(name);
        if (key.isNotEmpty && seen.add(key)) {
          result.add(name);
        }
      }
    }
    return result;
  }

  Artist _buildArtistSummary(String artistName, List<Song> songs) {
    final target = normalizeArtist(artistName);
    var count = 0;
    var collabCount = 0;
    final albums = <String>{};
    String? coverArtPath;

    for (final song in songs) {
      final parts = splitArtists(song.trackArtistId.value);
      if (parts.any((p) => normalizeArtist(p) == target)) {
        count++;
        if (parts.length > 1) {
          collabCount++;
        }
        if (song.albumId != null && song.albumId!.value.isNotEmpty) {
          albums.add(song.albumId!.value);
        }
        coverArtPath ??= song.coverArtPath;
      }
    }

    return Artist(
      name: artistName,
      songCount: count,
      albumCount: albums.length,
      collaborationCount: collabCount,
      coverArtPath: coverArtPath,
    );
  }

  Album _buildAlbumSummary(String albumName, List<Song> songs) {
    Song? firstMatch;
    String? coverArtPath;
    var count = 0;

    for (final song in songs) {
      if (song.albumId?.value == albumName) {
        firstMatch ??= song;
        coverArtPath ??= song.coverArtPath;
        count++;
      }
    }

    return Album(
      id: albumName,
      name: albumName,
      artist: firstMatch?.albumArtistId?.value ??
          firstMatch?.trackArtistId.value ??
          'Unknown Artist',
      songCount: count,
      coverArtPath: coverArtPath,
    );
  }

  Future<void> _playSearchSongs(List<Song> songs, int startIndex) async {
    final error = await ref.read(playbackControllerProvider.notifier).playSongs(
          queueIdStr: 'search_results',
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = ref.watch(globalSearchQueryProvider);
    final searchAsync = ref.watch(globalSearchResultsProvider);
    final cacheSize = (48 * MediaQuery.devicePixelRatioOf(context)).round();

    return MultiSelectionShortcuts(
      controller: _selection,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (context, value, _) {
                    return TextField(
                      controller: _searchController,
                      onChanged: _onQueryChanged,
                      autofocus: false,
                      decoration: InputDecoration(
                        hintText: 'Search songs, artists, albums...',
                        prefixIcon:
                            const Icon(PhosphorIconsRegular.magnifyingGlass),
                        suffixIcon: (value.text.isNotEmpty || query.isNotEmpty)
                            ? IconButton(
                                icon: const Icon(PhosphorIconsRegular.x),
                                onPressed: _clearSearch,
                              )
                            : null,
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: query.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              PhosphorIconsRegular.magnifyingGlass,
                              size: 64,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Find your music',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    : searchAsync.when(
                        data: (results) {
                          final songs = results.songs;
                          final displayArtists =
                              _resolveDisplayArtists(results.artists, query);
                          final albums = results.albums;

                          if (songs.isEmpty &&
                              displayArtists.isEmpty &&
                              albums.isEmpty) {
                            return const Center(
                              child: Text('No results found.'),
                            );
                          }

                          return Column(
                            children: [
                              Expanded(
                                child: CustomScrollView(
                                  slivers: [
                                    const SliverToBoxAdapter(
                                      child: SizedBox(height: 8),
                                    ),
                                    if (displayArtists.isNotEmpty) ...[
                                      SliverToBoxAdapter(
                                        child: _SearchSectionHeader(
                                          title: 'Artists',
                                          theme: theme,
                                        ),
                                      ),
                                      SliverList.builder(
                                        itemCount: displayArtists.length,
                                        itemBuilder: (context, index) {
                                          final artistName =
                                              displayArtists[index];
                                          return ListTile(
                                            leading: const CircleAvatar(
                                              child: Icon(
                                                PhosphorIconsRegular.user,
                                              ),
                                            ),
                                            title: Text(artistName),
                                            subtitle: const Text('Artist'),
                                            onTap: () {
                                              final summary =
                                                  _buildArtistSummary(
                                                artistName,
                                                songs,
                                              );
                                              unawaited(
                                                Navigator.of(context).push(
                                                  MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        ArtistDetailScreen(
                                                      artist: summary,
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      ),
                                      const SliverToBoxAdapter(
                                          child: Divider()),
                                    ],
                                    if (albums.isNotEmpty) ...[
                                      SliverToBoxAdapter(
                                        child: _SearchSectionHeader(
                                          title: 'Albums',
                                          theme: theme,
                                        ),
                                      ),
                                      SliverList.builder(
                                        itemCount: albums.length,
                                        itemBuilder: (context, index) {
                                          final albumName = albums[index];
                                          return ListTile(
                                            leading: Container(
                                              width: 48,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                color: theme.colorScheme
                                                    .surfaceContainerHighest,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const Icon(
                                                PhosphorIconsRegular.disc,
                                              ),
                                            ),
                                            title: Text(
                                              albumName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            subtitle: const Text('Album'),
                                            onTap: () {
                                              final summary =
                                                  _buildAlbumSummary(
                                                albumName,
                                                songs,
                                              );
                                              unawaited(
                                                Navigator.of(context).push(
                                                  MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        AlbumDetailScreen(
                                                      album: summary,
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      ),
                                      const SliverToBoxAdapter(
                                          child: Divider()),
                                    ],
                                    if (songs.isNotEmpty) ...[
                                      SliverToBoxAdapter(
                                        child: _SearchSectionHeader(
                                          title: 'Songs',
                                          theme: theme,
                                        ),
                                      ),
                                      SliverFixedExtentList.builder(
                                        itemExtent: _searchSongItemExtent,
                                        itemCount: songs.length,
                                        itemBuilder: (context, index) {
                                          final song = songs[index];
                                          return ListenableBuilder(
                                            listenable: _selection,
                                            builder: (context, _) {
                                              final isSelected = _selection
                                                  .isSelected(song.id.value);
                                              final selectionActive =
                                                  _selection.isActive;

                                              final art = ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                child: song.coverArtPath != null
                                                    ? Image.file(
                                                        File(
                                                          song.coverArtPath!,
                                                        ),
                                                        width: 48,
                                                        height: 48,
                                                        fit: BoxFit.cover,
                                                        cacheWidth: cacheSize,
                                                        errorBuilder: (_, __,
                                                                ___) =>
                                                            _SearchSongArtFallback(
                                                          theme: theme,
                                                        ),
                                                      )
                                                    : _SearchSongArtFallback(
                                                        theme: theme,
                                                      ),
                                              );

                                              return ListTile(
                                                selected: isSelected,
                                                selectedTileColor: theme
                                                    .colorScheme
                                                    .primaryContainer
                                                    .withValues(alpha: 0.28),
                                                leading: SelectableSongLeading(
                                                  isSelected: isSelected,
                                                  selectionActive:
                                                      selectionActive,
                                                  child: art,
                                                ),
                                                title: Text(
                                                  song.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                subtitle: Text(
                                                  song.trackArtistId.value,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                trailing: selectionActive
                                                    ? null
                                                    : IconButton(
                                                        icon: const Icon(
                                                          PhosphorIconsRegular
                                                              .dotsThreeVertical,
                                                        ),
                                                        onPressed: () {
                                                          unawaited(
                                                            showModalBottomSheet<
                                                                void>(
                                                              context: context,
                                                              backgroundColor:
                                                                  Colors
                                                                      .transparent,
                                                              isScrollControlled:
                                                                  true,
                                                              builder: (_) =>
                                                                  SongContextMenu(
                                                                song: song,
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      ),
                                                onTap: () {
                                                  final consumed =
                                                      _selection.handleTap(
                                                    song,
                                                    index,
                                                    songAt: (i) => (i >= 0 &&
                                                            i < songs.length)
                                                        ? songs[i]
                                                        : null,
                                                    totalCount: songs.length,
                                                  );
                                                  if (!consumed) {
                                                    unawaited(
                                                      _playSearchSongs(
                                                        songs,
                                                        index,
                                                      ),
                                                    );
                                                  }
                                                },
                                                onLongPress: () =>
                                                    _selection.handleLongPress(
                                                  song,
                                                  index,
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      ),
                                    ],
                                    const SliverToBoxAdapter(
                                      child: SizedBox(height: 8),
                                    ),
                                  ],
                                ),
                              ),
                              MultiSelectionBar(
                                controller: _selection,
                                onSelectAll: () => _selection.selectAll(songs),
                                queueIdPrefix: 'search_selection',
                              ),
                            ],
                          );
                        },
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, st) => Center(child: Text('Error: $e')),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchSectionHeader extends StatelessWidget {
  const _SearchSectionHeader({
    required this.title,
    required this.theme,
  });

  final String title;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _SearchSongArtFallback extends StatelessWidget {
  const _SearchSongArtFallback({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      color: theme.colorScheme.surfaceContainerHighest,
      child: const Icon(PhosphorIconsRegular.musicNotes),
    );
  }
}

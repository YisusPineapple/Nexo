import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../domain/entities/library_aggregates.dart';
import '../../../domain/entities/queue_source.dart';
import '../../controllers/song_selection_controller.dart';
import '../../providers/grouped_library_providers.dart';
import '../../providers/playback_providers.dart';
import '../../widgets/alphabetical_scroll_view.dart';
import '../../widgets/multi_selection_bar.dart';
import '../../widgets/soft_card.dart';

const double _folderRowExtent = 76.0;

class FoldersScreen extends ConsumerStatefulWidget {
  const FoldersScreen({super.key});

  @override
  ConsumerState<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends ConsumerState<FoldersScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final foldersAsync = ref.watch(foldersProvider);
    final theme = Theme.of(context);

    return foldersAsync.when(
      data: (folders) {
        if (folders.isEmpty) {
          return const Center(child: Text('No folders found.'));
        }

        final list = ListView.builder(
          controller: _scrollController,
          itemExtent: _folderRowExtent,
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: folders.length,
          itemBuilder: (context, index) {
            final folder = folders[index];
            final countLabel =
                folder.songCount == 1 ? '1 song' : '${folder.songCount} songs';
            return SoftCard(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              onTap: () {
                unawaited(
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FolderDetailScreen(folder: folder),
                    ),
                  ),
                );
              },
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      PhosphorIconsFill.folder,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          folder.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          folder.path,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(countLabel, style: theme.textTheme.bodySmall),
                  const SizedBox(width: 8),
                  const Icon(PhosphorIconsRegular.caretRight, size: 16),
                ],
              ),
            );
          },
        );

        return AlphabeticalScrollView(
          controller: _scrollController,
          itemCount: folders.length,
          itemExtent: _folderRowExtent,
          labelBuilder: (index) => folders[index].name,
          child: list,
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }
}

class FolderDetailScreen extends ConsumerStatefulWidget {
  const FolderDetailScreen({super.key, required this.folder});

  final FolderSummary folder;

  @override
  ConsumerState<FolderDetailScreen> createState() => _FolderDetailScreenState();
}

class _FolderDetailScreenState extends ConsumerState<FolderDetailScreen> {
  final SongSelectionController _selection = SongSelectionController();

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final songsAsync = ref.watch(folderSongsProvider(widget.folder.path));
    final folderSource = FolderQueueSource(
      folderPath: widget.folder.path,
      folderName: widget.folder.name,
    );
    final theme = Theme.of(context);

    return MultiSelectionShortcuts(
      controller: _selection,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.folder.name, style: theme.textTheme.titleMedium),
              Text(
                widget.folder.path,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        body: songsAsync.when(
          data: (songs) {
            if (songs.isEmpty) {
              return const Center(child: Text('No songs found.'));
            }
            return Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    itemExtent: 72.0,
                    itemCount: songs.length,
                    itemBuilder: (context, index) {
                      final song = songs[index];
                      return ListenableBuilder(
                        listenable: _selection,
                        builder: (context, _) {
                          final isSelected =
                              _selection.isSelected(song.id.value);
                          return ListTile(
                            selected: isSelected,
                            selectedTileColor: theme
                                .colorScheme.primaryContainer
                                .withValues(alpha: 0.28),
                            leading: SelectableSongLeading(
                              isSelected: isSelected,
                              selectionActive: _selection.isActive,
                              child: const SizedBox(
                                width: 48,
                                height: 48,
                                child: Icon(PhosphorIconsRegular.fileAudio),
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
                            onTap: () async {
                              final consumed = _selection.handleTap(
                                song,
                                index,
                                songAt: (i) => (i >= 0 && i < songs.length)
                                    ? songs[i]
                                    : null,
                                totalCount: songs.length,
                              );
                              if (consumed) {
                                return;
                              }
                              final error = await ref
                                  .read(playbackControllerProvider.notifier)
                                  .playSongs(
                                    queueIdStr: 'folder_${widget.folder.path}',
                                    songs: songs,
                                    startIndex: index,
                                    source: folderSource,
                                  );
                              if (error != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(error)),
                                );
                              }
                            },
                            onLongPress: () =>
                                _selection.handleLongPress(song, index),
                          );
                        },
                      );
                    },
                  ),
                ),
                MultiSelectionBar(
                  controller: _selection,
                  onSelectAll: () => _selection.selectAll(songs),
                  queueSource: folderSource,
                  queueIdPrefix: 'folder_${widget.folder.name}',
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

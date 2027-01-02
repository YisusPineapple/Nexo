import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/error/failures.dart';
import '../../../domain/entities/playlist.dart';
import '../../../domain/entities/queue_source.dart';
import '../../../domain/entities/song.dart';
import '../../controllers/song_selection_controller.dart';
import '../../providers/playback_providers.dart';
import '../../providers/playlist_providers.dart';
import '../../widgets/alphabetical_scroll_view.dart';
import '../../widgets/multi_selection_bar.dart';

enum _PlaylistAction { rename, export, delete }

const double _playlistRowExtent = 76.0;

class PlaylistsScreen extends ConsumerStatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _showCreateOrRenameDialog(
    BuildContext context, {
    Playlist? existingPlaylist,
  }) async {
    final isRename = existingPlaylist != null;
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(playlistControllerProvider);

    final name = await showDialog<String>(
      context: context,
      builder: (_) => _PlaylistNameDialog(
        title: isRename ? 'Rename Playlist' : 'New Playlist',
        confirmLabel: isRename ? 'Save' : 'Create',
        initialName: existingPlaylist?.name ?? '',
      ),
    );

    if (name == null || name.isEmpty) {
      return;
    }

    final String? error;
    if (isRename) {
      error = await controller.renamePlaylist(existingPlaylist.id.value, name);
    } else {
      error = await controller.createPlaylist(name);
    }

    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _confirmDeletePlaylist(
    BuildContext context,
    Playlist playlist,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(playlistControllerProvider);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Playlist?'),
        content: Text(
          'Delete "${playlist.name}"? Your songs will not be removed from '
          'your library.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogCtx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    final error = await controller.deletePlaylist(playlist.id.value);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _handleExport(BuildContext context, Playlist playlist) async {
    final String? path = await FilePicker.platform.getDirectoryPath();
    if (path == null || !context.mounted) {
      return;
    }

    final error = await ref
        .read(playlistControllerProvider)
        .exportPlaylist(playlist.id.value, path);
    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Playlist exported successfully to $path'),
      ),
    );
  }

  Future<void> _handleImport(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['m3u', 'm3u8'],
    );

    final path = result?.files.single.path;
    if (path == null || !context.mounted) {
      return;
    }

    final error =
        await ref.read(playlistControllerProvider).importPlaylist(path);
    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Playlist imported successfully')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final playlistsAsync = ref.watch(playlistsProvider);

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
                    'Playlists',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(PhosphorIconsRegular.downloadSimple),
                    tooltip: 'Import Playlist (.m3u/.m3u8)',
                    onPressed: () => unawaited(_handleImport(context)),
                  ),
                  IconButton(
                    icon: const Icon(PhosphorIconsRegular.plus),
                    tooltip: 'New Playlist',
                    onPressed: () =>
                        unawaited(_showCreateOrRenameDialog(context)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: playlistsAsync.when(
                data: (playlists) {
                  if (playlists.isEmpty) {
                    return const Center(child: Text('No playlists yet.'));
                  }

                  final list = ListView.builder(
                    controller: _scrollController,
                    itemExtent: _playlistRowExtent,
                    itemCount: playlists.length,
                    itemBuilder: (context, index) {
                      final playlist = playlists[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color:
                                Theme.of(context).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            PhosphorIconsFill.playlist,
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimaryContainer,
                          ),
                        ),
                        title: Text(
                          playlist.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        trailing: PopupMenuButton<_PlaylistAction>(
                          icon: const Icon(
                            PhosphorIconsRegular.dotsThreeVertical,
                          ),
                          onSelected: (action) {
                            switch (action) {
                              case _PlaylistAction.rename:
                                unawaited(
                                  _showCreateOrRenameDialog(
                                    context,
                                    existingPlaylist: playlist,
                                  ),
                                );
                              case _PlaylistAction.export:
                                unawaited(_handleExport(context, playlist));
                              case _PlaylistAction.delete:
                                unawaited(
                                  _confirmDeletePlaylist(context, playlist),
                                );
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: _PlaylistAction.rename,
                              child: Text('Rename'),
                            ),
                            PopupMenuItem(
                              value: _PlaylistAction.export,
                              child: Text('Export (.m3u8)'),
                            ),
                            PopupMenuItem(
                              value: _PlaylistAction.delete,
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                        onTap: () {
                          unawaited(
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    PlaylistDetailScreen(playlist: playlist),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );

                  return AlphabeticalScrollView(
                    controller: _scrollController,
                    itemCount: playlists.length,
                    itemExtent: _playlistRowExtent,
                    labelBuilder: (index) => playlists[index].name,
                    child: list,
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) {
                  final msg = e is Failure ? e.message : e.toString();
                  return Center(child: Text('Error: $msg'));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistNameDialog extends StatefulWidget {
  const _PlaylistNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.initialName,
  });

  final String title;
  final String confirmLabel;
  final String initialName;

  @override
  State<_PlaylistNameDialog> createState() => _PlaylistNameDialogState();
}

class _PlaylistNameDialogState extends State<_PlaylistNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration(hintText: 'Playlist name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class PlaylistDetailScreen extends ConsumerStatefulWidget {
  const PlaylistDetailScreen({super.key, required this.playlist});

  final Playlist playlist;

  @override
  ConsumerState<PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen> {
  final SongSelectionController _selection = SongSelectionController();

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  Future<void> _removeSelectedSongs(
    List<Song> allSongs,
    List<Song> selectedSongs,
  ) async {
    final selectedIds = selectedSongs.map((s) => s.id.value).toSet();
    final positions = <int>[];
    for (var i = 0; i < allSongs.length; i++) {
      if (selectedIds.contains(allSongs[i].id.value)) {
        positions.add(i);
      }
    }
    if (positions.isEmpty) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final err = await ref
        .read(playlistControllerProvider)
        .removeSongsAtPositions(widget.playlist.id.value, positions);
    if (!mounted) {
      return;
    }
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(err)));
    } else {
      final count = positions.length;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Removed $count ${count == 1 ? 'song' : 'songs'} from ${widget.playlist.name}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final songsAsync =
        ref.watch(playlistSongsProvider(widget.playlist.id.value));
    final theme = Theme.of(context);
    final cacheSize = (48 * MediaQuery.devicePixelRatioOf(context)).round();
    final playlistSource = PlaylistQueueSource(
      playlistId: widget.playlist.id.value,
      playlistName: widget.playlist.name,
    );

    Widget fallback() {
      return Container(
        width: 48,
        height: 48,
        color: theme.colorScheme.surfaceContainerHighest,
        child: const Icon(PhosphorIconsRegular.musicNotes),
      );
    }

    return MultiSelectionShortcuts(
      controller: _selection,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.playlist.name)),
        body: songsAsync.when(
          data: (songs) {
            if (songs.isEmpty) {
              return const Center(child: Text('This playlist is empty.'));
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
                          final selectionActive = _selection.isActive;

                          final art = ClipRRect(
                            borderRadius: BorderRadius.circular(4),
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
                          );

                          final tile = ListTile(
                            selected: isSelected,
                            selectedTileColor: theme
                                .colorScheme.primaryContainer
                                .withValues(alpha: 0.28),
                            leading: SelectableSongLeading(
                              isSelected: isSelected,
                              selectionActive: selectionActive,
                              child: art,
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
                                    queueIdStr:
                                        'playlist_${widget.playlist.id.value}',
                                    songs: songs,
                                    startIndex: index,
                                    source: playlistSource,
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

                          final key = ValueKey('${song.id.value}_$index');
                          if (selectionActive) {
                            return KeyedSubtree(key: key, child: tile);
                          }

                          return Dismissible(
                            key: key,
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: theme.colorScheme.error,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 16),
                              child: Icon(
                                PhosphorIconsRegular.trash,
                                color: theme.colorScheme.onError,
                              ),
                            ),
                            onDismissed: (_) async {
                              final messenger = ScaffoldMessenger.of(context);
                              final controller =
                                  ref.read(playlistControllerProvider);
                              final error = await controller.removeSong(
                                widget.playlist.id.value,
                                index,
                              );
                              if (error != null) {
                                messenger.showSnackBar(
                                  SnackBar(content: Text(error)),
                                );
                                return;
                              }

                              messenger.hideCurrentSnackBar();
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text('Removed "${song.title}"'),
                                  action: SnackBarAction(
                                    label: 'Undo',
                                    onPressed: () async {
                                      final undoError =
                                          await controller.restoreSong(
                                        widget.playlist.id.value,
                                        song.id.value,
                                        index,
                                      );
                                      if (undoError != null) {
                                        messenger.showSnackBar(
                                          SnackBar(content: Text(undoError)),
                                        );
                                      }
                                    },
                                  ),
                                ),
                              );
                            },
                            child: tile,
                          );
                        },
                      );
                    },
                  ),
                ),
                MultiSelectionBar(
                  controller: _selection,
                  onSelectAll: () => _selection.selectAll(songs),
                  queueSource: playlistSource,
                  queueIdPrefix: 'playlist_${widget.playlist.id.value}',
                  onRemoveSelected: (selected) =>
                      _removeSelectedSongs(songs, selected),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) {
            final msg = e is Failure ? e.message : e.toString();
            return Center(child: Text('Error: $msg'));
          },
        ),
      ),
    );
  }
}

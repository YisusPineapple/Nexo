import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../domain/entities/playback_queue.dart';
import '../../domain/entities/queue_source.dart';
import '../providers/playback_providers.dart';
import '../widgets/queue_tab_strip.dart';

class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  String _queueDisplayName(PlaybackQueue queue) {
    final custom = queue.name?.trim();
    if (custom != null && custom.isNotEmpty) {
      return custom;
    }
    return switch (queue.source) {
      AlbumQueueSource(:final albumName) => albumName,
      ArtistQueueSource(:final artistName) => artistName,
      PlaylistQueueSource(:final playlistName) => playlistName,
      FolderQueueSource(:final folderName) => folderName,
      GenreQueueSource(:final genreName) => genreName,
      ManualQueueSource() => 'Playback Queue',
    };
  }

  void _showOptionsSheet(BuildContext context) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const _QueueOptionsSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(playbackControllerProvider).valueOrNull;

    if (queue == null || queue.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Playback Queue')),
        body: const Column(
          children: [
            QueueTabStrip(),
            Expanded(
              child: Center(child: Text('The queue is empty.')),
            ),
          ],
        ),
      );
    }

    final theme = Theme.of(context);
    final cacheSize = (48 * MediaQuery.devicePixelRatioOf(context)).round();
    final queueCountLabel =
        queue.songs.length == 1 ? '1 song' : '${queue.songs.length} songs';
    final statusParts = <String>[
      queueCountLabel,
      if (queue.isLocked) 'Locked',
      if (!queue.allowDuplicates) 'No duplicates',
      if (queue.autoplayEnabled) 'Autoplay',
    ];

    Widget fallback() {
      return Container(
        width: 48,
        height: 48,
        color: theme.colorScheme.surfaceContainerHighest,
        child: const Icon(PhosphorIconsRegular.musicNotes),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _queueDisplayName(queue),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              statusParts.join(' · '),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: queue.isLocked ? 'Unlock queue' : 'Lock queue',
            icon: Icon(
              queue.isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
            ),
            onPressed: () async {
              final err = await ref
                  .read(playbackControllerProvider.notifier)
                  .setQueueLocked(queue.id, !queue.isLocked);
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err)),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Queue rules & options',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _showOptionsSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          const QueueTabStrip(),
          Expanded(
            child: ReorderableListView.builder(
              itemCount: queue.songs.length,
              onReorderItem: (int oldIndex, int newIndex) async {
                final err = await ref
                    .read(playbackControllerProvider.notifier)
                    .reorderQueue(oldIndex, newIndex);
                if (err != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err)),
                  );
                }
              },
              itemBuilder: (context, index) {
                final song = queue.songs[index];
                final isCurrent = index == queue.currentIndex;

                final tile = ListTile(
                  selected: isCurrent,
                  selectedTileColor:
                      theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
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
                    style: TextStyle(
                      fontWeight:
                          isCurrent ? FontWeight.bold : FontWeight.normal,
                      color: isCurrent ? theme.colorScheme.primary : null,
                    ),
                  ),
                  subtitle: Text(
                    song.trackArtistId.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: queue.isLocked
                      ? Icon(
                          Icons.lock_outline,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        )
                      : ReorderableDragStartListener(
                          index: index,
                          child: const Icon(
                            PhosphorIconsRegular.dotsSixVertical,
                            size: 28,
                          ),
                        ),
                  onTap: () {
                    unawaited(
                      ref
                          .read(playbackControllerProvider.notifier)
                          .skipToIndex(index),
                    );
                  },
                );

                final key = ValueKey('${song.id.value}_$index');
                if (queue.isLocked) {
                  return KeyedSubtree(key: key, child: tile);
                }

                return Dismissible(
                  key: key,
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: theme.colorScheme.errorContainer,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: Icon(
                      Icons.delete_outline,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                  ),
                  onDismissed: (_) async {
                    final messenger = ScaffoldMessenger.of(context);
                    final notifier =
                        ref.read(playbackControllerProvider.notifier);
                    final err = await notifier.removeSongAt(index);
                    if (!context.mounted) {
                      return;
                    }
                    if (err != null) {
                      messenger.showSnackBar(SnackBar(content: Text(err)));
                      return;
                    }
                    messenger.clearSnackBars();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('Removed "${song.title}"'),
                        action: SnackBarAction(
                          label: 'Undo',
                          onPressed: () {
                            unawaited(notifier.restoreSongAt(index, song));
                          },
                        ),
                      ),
                    );
                  },
                  child: tile,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueOptionsSheet extends ConsumerWidget {
  const _QueueOptionsSheet();

  Future<void> _rename(
      BuildContext context, WidgetRef ref, PlaybackQueue queue) async {
    final controller = TextEditingController(text: queue.name ?? '');
    try {
      final newName = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Rename Queue'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Custom name (blank for default)',
            ),
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (newName != null && context.mounted) {
        final err = await ref
            .read(playbackControllerProvider.notifier)
            .renameQueue(queue.id, newName);
        if (err != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err)),
          );
        }
      }
    } finally {
      controller.dispose();
    }
  }

  void _showErrorIfAny(BuildContext context, String? error) {
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(playbackControllerProvider).valueOrNull;
    if (queue == null) {
      return const SizedBox.shrink();
    }
    final notifier = ref.read(playbackControllerProvider.notifier);
    final dupCount = queue.duplicateCount;
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(
                'Queue Rules & Options',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Rename queue tab'),
              subtitle: Text(queue.name ?? 'Using source name'),
              onTap: () => unawaited(_rename(context, ref, queue)),
            ),
            SwitchListTile(
              secondary: Icon(
                queue.isLocked ? Icons.lock_outline : Icons.lock_open_outlined,
              ),
              title: const Text('Lock queue'),
              subtitle: const Text(
                'Prevent replacing, reordering, removing, or closing this queue',
              ),
              value: queue.isLocked,
              onChanged: (val) async {
                final err = await notifier.setQueueLocked(queue.id, val);
                if (context.mounted) {
                  _showErrorIfAny(context, err);
                }
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.filter_1_outlined),
              title: const Text('No duplicates'),
              subtitle: const Text('Block adding tracks already in this queue'),
              value: !queue.allowDuplicates,
              onChanged: (noDup) async {
                final err =
                    await notifier.setQueueAllowDuplicates(queue.id, !noDup);
                if (context.mounted) {
                  _showErrorIfAny(context, err);
                }
              },
            ),
            if (dupCount > 0)
              ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: Text(
                  'Remove $dupCount ${dupCount == 1 ? 'duplicate' : 'duplicates'}',
                ),
                enabled: !queue.isLocked,
                onTap: queue.isLocked
                    ? null
                    : () async {
                        final err = await notifier.removeDuplicates();
                        if (context.mounted) {
                          Navigator.pop(context);
                          _showErrorIfAny(context, err);
                        }
                      },
              ),
            SwitchListTile(
              secondary: const Icon(Icons.album_outlined),
              title: const Text('Album straight-through'),
              subtitle: const Text(
                'Keep original track order and disable shuffle for this queue',
              ),
              value: queue.albumStraightThrough,
              onChanged: (val) async {
                final err = await notifier.setQueueAlbumStraightThrough(
                  queue.id,
                  val,
                );
                if (context.mounted) {
                  _showErrorIfAny(context, err);
                }
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Local autoplay'),
              subtitle: const Text(
                'Append offline library picks when queue ends (Repeat Off)',
              ),
              value: queue.autoplayEnabled,
              onChanged: (val) async {
                final err =
                    await notifier.setQueueAutoplayEnabled(queue.id, val);
                if (context.mounted) {
                  _showErrorIfAny(context, err);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt_rounded),
              title: const Text('Reset autoplay recommendations'),
              onTap: () {
                notifier.resetAutoplayRecommendations();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Autoplay recommendations reset'),
                  ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transition rule',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<QueueTransitionRule>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: QueueTransitionRule.inheritGlobal,
                        label: Text('Global'),
                      ),
                      ButtonSegment(
                        value: QueueTransitionRule.gapless,
                        label: Text('Gapless'),
                      ),
                      ButtonSegment(
                        value: QueueTransitionRule.crossfade,
                        label: Text('Crossfade'),
                      ),
                    ],
                    selected: {queue.transitionRule},
                    onSelectionChanged: (sel) async {
                      final err = await notifier.setQueueTransitionRule(
                        queue.id,
                        sel.first,
                      );
                      if (context.mounted) {
                        _showErrorIfAny(context, err);
                      }
                    },
                  ),
                ],
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Duplicate queue as new tab'),
              onTap: () async {
                final err = await notifier.duplicateQueue(queue.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  _showErrorIfAny(context, err);
                }
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_sweep_outlined, color: colors.error),
              title: Text(
                'Clear queue',
                style: TextStyle(color: colors.error),
              ),
              enabled: !queue.isLocked,
              onTap: queue.isLocked
                  ? null
                  : () async {
                      final err = await notifier.clearQueue();
                      if (context.mounted) {
                        Navigator.pop(context);
                        _showErrorIfAny(context, err);
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }
}

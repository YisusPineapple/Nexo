import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../providers/playback_providers.dart';
import '../widgets/queue_tab_strip.dart';

class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(playbackControllerProvider).valueOrNull;

    if (queue == null || queue.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Playback Queue')),
        body: const Center(child: Text('The queue is empty.')),
      );
    }

    final theme = Theme.of(context);
    final cacheSize = (48 * MediaQuery.devicePixelRatioOf(context)).round();
    final queueCountLabel =
        queue.songs.length == 1 ? '1 song' : '${queue.songs.length} songs';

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
            const Text('Playback Queue'),
            Text(
              queueCountLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          const QueueTabStrip(),
          Expanded(
            child: ReorderableListView.builder(
              itemCount: queue.songs.length,
              onReorderItem: (int oldIndex, int newIndex) {
                unawaited(
                  ref
                      .read(playbackControllerProvider.notifier)
                      .reorderQueue(oldIndex, newIndex),
                );
              },
              itemBuilder: (context, index) {
                final song = queue.songs[index];
                final isCurrent = index == queue.currentIndex;

                return ListTile(
                  key: ValueKey('${song.id.value}_$index'),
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
                  trailing: ReorderableDragStartListener(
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
              },
            ),
          ),
        ],
      ),
    );
  }
}

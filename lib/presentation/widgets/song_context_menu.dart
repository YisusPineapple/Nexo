import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../domain/entities/item_interaction.dart';
import '../../domain/entities/queue_source.dart';
import '../../domain/entities/song.dart';
import '../providers/playback_providers.dart';
import '../providers/user_metrics_providers.dart';
import 'add_to_playlist_dialog.dart';

class SongContextMenu extends ConsumerWidget {
  const SongContextMenu({super.key, required this.song});

  final Song song;

  void _showSongInfo(BuildContext context) {
    final cacheInfoSize =
        (160 * MediaQuery.devicePixelRatioOf(context)).round();
    Navigator.pop(context);
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: const Text('Song Info', textAlign: TextAlign.center),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (song.coverArtPath != null)
                  Center(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.file(
                        File(song.coverArtPath!),
                        width: 160,
                        height: 160,
                        fit: BoxFit.cover,
                        cacheWidth: cacheInfoSize,
                        errorBuilder: (_, __, ___) => Container(
                          width: 160,
                          height: 160,
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: const Icon(
                            PhosphorIconsRegular.musicNotes,
                            size: 48,
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                _InfoRow(label: 'Title', value: song.title),
                _InfoRow(label: 'Artist', value: song.trackArtistId.value),
                if (song.albumArtistId != null)
                  _InfoRow(
                    label: 'Album Artist',
                    value: song.albumArtistId!.value,
                  ),
                _InfoRow(
                  label: 'Album',
                  value: song.albumId?.value ?? 'Unknown',
                ),
                if (song.trackNumber != null)
                  _InfoRow(
                    label: 'Track',
                    value: song.trackTotal != null
                        ? '${song.trackNumber} / ${song.trackTotal}'
                        : '${song.trackNumber}',
                  ),
                if (song.discNumber != null)
                  _InfoRow(
                    label: 'Disc',
                    value: song.discTotal != null
                        ? '${song.discNumber} / ${song.discTotal}'
                        : '${song.discNumber}',
                  ),
                if (song.year != null)
                  _InfoRow(label: 'Year', value: '${song.year}'),
                if (song.genreNames.isNotEmpty)
                  _InfoRow(
                    label: 'Genres',
                    value: song.genreNames.join(', '),
                  ),
                if (song.composer != null)
                  _InfoRow(label: 'Composer', value: song.composer!),
                if (song.publisher != null)
                  _InfoRow(
                    label: 'Label / Publisher',
                    value: song.publisher!,
                  ),
                if (song.copyright != null)
                  _InfoRow(label: 'Copyright', value: song.copyright!),
                if (song.isrc != null)
                  _InfoRow(label: 'ISRC', value: song.isrc!),
                if (song.upc != null)
                  _InfoRow(label: 'UPC / Barcode', value: song.upc!),
                if (song.isExplicit != null)
                  _InfoRow(
                    label: 'Advisory',
                    value: song.isExplicit! ? 'Explicit' : 'Clean',
                  ),
                if (song.comment != null)
                  _InfoRow(label: 'Comment', value: song.comment!),
                _InfoRow(
                  label: 'Format',
                  value: song.format.name.toUpperCase(),
                ),
                _InfoRow(
                  label: 'Size',
                  value:
                      '${(song.fileSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB',
                ),
                _InfoRow(label: 'File Path', value: song.filePath),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _enqueueOrStart(
    BuildContext context,
    WidgetRef ref, {
    required bool playNext,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(playbackControllerProvider.notifier);
    final hasActiveQueue =
        ref.read(playbackControllerProvider).valueOrNull != null;

    if (!hasActiveQueue) {
      final error = await notifier.playSongs(
        queueIdStr: 'manual_${DateTime.now().millisecondsSinceEpoch}',
        songs: [song],
        startIndex: 0,
        source: const ManualQueueSource(),
      );
      if (context.mounted) {
        Navigator.pop(context);
      }
      if (error != null) {
        messenger.showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }

    if (playNext) {
      await notifier.addSongNext(song);
    } else {
      await notifier.addSongLast(song);
    }

    if (context.mounted) {
      Navigator.pop(context);
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          playNext ? 'Added to play next' : 'Added to end of queue',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cacheHeaderSize =
        (56 * MediaQuery.devicePixelRatioOf(context)).round();

    final interactionAsync = ref.watch(itemInteractionProvider(
      (id: song.id.value.toString(), type: ItemType.song),
    ));
    final interaction = interactionAsync.valueOrNull;

    Widget headerFallback() {
      return Container(
        width: 56,
        height: 56,
        color: theme.colorScheme.surfaceContainerHighest,
        child: Icon(
          PhosphorIconsRegular.musicNotes,
          color: theme.colorScheme.primary,
        ),
      );
    }

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 24,
              spreadRadius: 2,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color:
                      theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: song.coverArtPath != null
                        ? Image.file(
                            File(song.coverArtPath!),
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            cacheWidth: cacheHeaderSize,
                            errorBuilder: (_, __, ___) => headerFallback(),
                          )
                        : headerFallback(),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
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
                  IconButton(
                    icon: Icon(
                      interaction == InteractionType.dislike
                          ? PhosphorIconsFill.heartBreak
                          : PhosphorIconsRegular.heartBreak,
                      color: interaction == InteractionType.dislike
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    onPressed: () async {
                      unawaited(
                        ref
                            .read(userMetricsControllerProvider)
                            .toggleInteraction(
                              song.id.value.toString(),
                              ItemType.song,
                              InteractionType.dislike,
                            ),
                      );
                      await Future.delayed(const Duration(milliseconds: 300));
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                    },
                  ),
                  IconButton(
                    icon: Icon(
                      interaction == InteractionType.like
                          ? PhosphorIconsFill.heart
                          : PhosphorIconsRegular.heart,
                      color: interaction == InteractionType.like
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    onPressed: () async {
                      unawaited(
                        ref
                            .read(userMetricsControllerProvider)
                            .toggleInteraction(
                              song.id.value.toString(),
                              ItemType.song,
                              InteractionType.like,
                            ),
                      );
                      await Future.delayed(const Duration(milliseconds: 300));
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                    },
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: theme.colorScheme.surfaceContainerHighest,
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              child: Column(
                children: [
                  _ActionTile(
                    icon: PhosphorIconsRegular.skipForward,
                    label: 'Play next',
                    onTap: () => unawaited(
                        _enqueueOrStart(context, ref, playNext: true)),
                  ),
                  _ActionTile(
                    icon: PhosphorIconsRegular.queue,
                    label: 'Add to queue',
                    onTap: () => unawaited(
                      _enqueueOrStart(context, ref, playNext: false),
                    ),
                  ),
                  _ActionTile(
                    icon: PhosphorIconsRegular.plusSquare,
                    label: 'Play in new tab',
                    onTap: () async {
                      final error = await ref
                          .read(playbackControllerProvider.notifier)
                          .playSongs(
                            queueIdStr:
                                'manual_${DateTime.now().millisecondsSinceEpoch}',
                            songs: [song],
                            startIndex: 0,
                            source: const ManualQueueSource(),
                            openAsNewTab: true,
                          );
                      if (context.mounted) {
                        Navigator.pop(context);
                        if (error != null) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(error)));
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Opened in new tab'),
                            ),
                          );
                        }
                      }
                    },
                  ),
                  _ActionTile(
                    icon: PhosphorIconsRegular.listPlus,
                    label: 'Add to playlist',
                    onTap: () {
                      Navigator.pop(context);
                      unawaited(
                        showDialog<void>(
                          context: context,
                          builder: (_) =>
                              AddToPlaylistDialog(songId: song.id.value),
                        ),
                      );
                    },
                  ),
                  _ActionTile(
                    icon: PhosphorIconsRegular.info,
                    label: 'Song info',
                    onTap: () => _showSongInfo(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Row(
            children: [
              Icon(icon, size: 22, color: theme.colorScheme.onSurface),
              const SizedBox(width: 16),
              Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

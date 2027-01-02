import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../domain/entities/queue_source.dart';
import '../../domain/entities/song.dart';
import '../controllers/song_selection_controller.dart';
import '../providers/playback_providers.dart';
import 'add_to_playlist_dialog.dart';

/// Listens for `Escape` at the [HardwareKeyboard] level so clearing active
/// multi-selection works on desktop even when clicking a `ListTile` does not
/// grant keyboard focus to the list subtree.
class MultiSelectionShortcuts extends StatefulWidget {
  const MultiSelectionShortcuts({
    super.key,
    required this.controller,
    required this.child,
  });

  final SongSelectionController controller;
  final Widget child;

  @override
  State<MultiSelectionShortcuts> createState() =>
      _MultiSelectionShortcutsState();
}

class _MultiSelectionShortcutsState extends State<MultiSelectionShortcuts> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    if (!widget.controller.isActive) {
      return false;
    }
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    if (!isCurrentRoute) {
      return false;
    }
    final focusWidget = FocusManager.instance.primaryFocus?.context?.widget;
    if (focusWidget is EditableText) {
      return false;
    }
    widget.controller.clear();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

/// Compact selection indicator badge overlaid on a song row thumbnail.
class SelectableSongLeading extends StatelessWidget {
  const SelectableSongLeading({
    super.key,
    required this.isSelected,
    required this.selectionActive,
    required this.child,
  });

  final bool isSelected;
  final bool selectionActive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!selectionActive) {
      return child;
    }
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: isSelected ? 0.55 : 0.85,
            child: child,
          ),
          Center(
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? colors.primary
                    : colors.surface.withValues(alpha: 0.85),
                border: Border.all(
                  color: isSelected ? colors.primary : colors.outline,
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
            ),
          ),
        ],
      ),
    );
  }
}

/// Tonal M3 action bar shown when [controller] has one or more selected songs.
///
/// Uses zero `BackdropFilter` passes to stay fast on target hardware.
class MultiSelectionBar extends ConsumerWidget {
  const MultiSelectionBar({
    super.key,
    required this.controller,
    required this.onSelectAll,
    this.selectAllLabel = 'Select all',
    this.queueSource = const ManualQueueSource(),
    this.queueIdPrefix = 'selection',
    this.onRemoveSelected,
    this.removeLabel = 'Remove',
  });

  final SongSelectionController controller;
  final VoidCallback onSelectAll;
  final String selectAllLabel;
  final QueueSource queueSource;
  final String queueIdPrefix;
  final Future<void> Function(List<Song> songs)? onRemoveSelected;
  final String removeLabel;

  Future<void> _playSelected(BuildContext context, WidgetRef ref) async {
    final songs = controller.selectedSongs;
    if (songs.isEmpty) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final error = await ref.read(playbackControllerProvider.notifier).playSongs(
          queueIdStr:
              '${queueIdPrefix}_${DateTime.now().millisecondsSinceEpoch}',
          songs: songs,
          startIndex: 0,
          source: queueSource,
        );
    controller.clear();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _enqueueSelected(
    BuildContext context,
    WidgetRef ref, {
    required bool playNext,
  }) async {
    final songs = controller.selectedSongs;
    if (songs.isEmpty) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(playbackControllerProvider.notifier);
    final hasActiveQueue =
        ref.read(playbackControllerProvider).valueOrNull != null;

    if (!hasActiveQueue) {
      await _playSelected(context, ref);
      return;
    }

    final result = playNext
        ? await notifier.addSongsNext(songs)
        : await notifier.addSongsLast(songs);
    controller.clear();

    if (result.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(result.error!)));
      return;
    }
    final addedLabel = result.added == 1 ? '1 song' : '${result.added} songs';
    final skippedSuffix = result.skipped > 0
        ? ' (${result.skipped} ${result.skipped == 1 ? 'duplicate' : 'duplicates'} skipped)'
        : '';
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          playNext
              ? 'Queued $addedLabel next$skippedSuffix'
              : 'Added $addedLabel to queue$skippedSuffix',
        ),
      ),
    );
  }

  void _addToPlaylist(BuildContext context) {
    final ids = controller.selectedSongIds;
    if (ids.isEmpty) {
      return;
    }
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => AddToPlaylistDialog(songIds: ids),
      ).then((_) => controller.clear()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.isActive) {
          return const SizedBox.shrink();
        }
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final count = controller.count;

        return Material(
          color: colors.surfaceContainerHigh,
          elevation: 2,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Clear selection',
                        icon: const Icon(PhosphorIconsRegular.x, size: 20),
                        onPressed: controller.clear,
                      ),
                      Text(
                        '$count selected',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: onSelectAll,
                        child: Text(selectAllLabel),
                      ),
                    ],
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _SelectionActionButton(
                          icon: PhosphorIconsFill.play,
                          label: 'Play',
                          onPressed: () =>
                              unawaited(_playSelected(context, ref)),
                        ),
                        const SizedBox(width: 6),
                        _SelectionActionButton(
                          icon: PhosphorIconsRegular.skipForward,
                          label: 'Next',
                          onPressed: () => unawaited(
                            _enqueueSelected(context, ref, playNext: true),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _SelectionActionButton(
                          icon: PhosphorIconsRegular.queue,
                          label: 'Queue',
                          onPressed: () => unawaited(
                            _enqueueSelected(context, ref, playNext: false),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _SelectionActionButton(
                          icon: PhosphorIconsRegular.listPlus,
                          label: 'Playlist',
                          onPressed: () => _addToPlaylist(context),
                        ),
                        if (onRemoveSelected != null) ...[
                          const SizedBox(width: 6),
                          _SelectionActionButton(
                            icon: PhosphorIconsRegular.trash,
                            label: removeLabel,
                            isDestructive: true,
                            onPressed: () async {
                              final songs = controller.selectedSongs;
                              controller.clear();
                              await onRemoveSelected!(songs);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SelectionActionButton extends StatelessWidget {
  const _SelectionActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: isDestructive ? colors.error : colors.onSurface,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        visualDensity: VisualDensity.compact,
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

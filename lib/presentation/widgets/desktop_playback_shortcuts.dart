import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/playback_settings.dart';
import '../../domain/entities/song.dart';
import '../../domain/value_objects/song_id.dart';
import '../providers/playback_providers.dart';
import '../providers/serialized_task_queue.dart';
import '../providers/settings_providers.dart';
import 'desktop_keyboard_shortcuts.dart';

const _seekStep = Duration(seconds: 5);

/// How long the last seek target is trusted over the position stream.
const _seekSettleTime = Duration(milliseconds: 500);

/// Connects [DesktopKeyboardShortcuts] to the playback and settings
/// controllers.
class DesktopPlaybackShortcuts extends ConsumerStatefulWidget {
  const DesktopPlaybackShortcuts({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DesktopPlaybackShortcuts> createState() =>
      _DesktopPlaybackShortcutsState();
}

class _DesktopPlaybackShortcutsState
    extends ConsumerState<DesktopPlaybackShortcuts> {
  final _volumeQueue = SerializedTaskQueue();
  final _sinceSeek = Stopwatch();
  Duration _seekTarget = Duration.zero;
  SongId? _seekSongId;

  @override
  Widget build(BuildContext context) {
    // Keep the streams subscribed (without rebuilding) so reads are current.
    ref.listen(playingStreamProvider, (_, __) {});
    ref.listen(positionStreamProvider, (_, __) {});
    ref.listen(durationStreamProvider, (_, __) {});

    return DesktopKeyboardShortcuts(
      onShortcut: _onShortcut,
      child: widget.child,
    );
  }

  bool _onShortcut(PlaybackShortcut shortcut) {
    if (shortcut == PlaybackShortcut.volumeUp ||
        shortcut == PlaybackShortcut.volumeDown) {
      final up = shortcut == PlaybackShortcut.volumeUp;
      unawaited(_volumeQueue.enqueue(() => _changeVolume(up: up)));
      return true;
    }

    final song = ref.read(playbackControllerProvider).valueOrNull?.currentSong;
    if (song == null) {
      return false;
    }

    final controller = ref.read(playbackControllerProvider.notifier);
    switch (shortcut) {
      case PlaybackShortcut.togglePlayPause:
        unawaited(controller.togglePlayPause());
      case PlaybackShortcut.next:
        unawaited(controller.skipNext());
      case PlaybackShortcut.previous:
        unawaited(controller.skipPrevious());
      case PlaybackShortcut.seekForward:
        _seekBy(song, _seekStep);
      case PlaybackShortcut.seekBackward:
        _seekBy(song, -_seekStep);
      case PlaybackShortcut.volumeUp:
      case PlaybackShortcut.volumeDown:
        break;
    }
    return true;
  }

  void _seekBy(Song song, Duration offset) {
    final isSettling = _sinceSeek.isRunning &&
        _sinceSeek.elapsed < _seekSettleTime &&
        _seekSongId == song.id;
    final base = isSettling
        ? _seekTarget
        : ref.read(positionStreamProvider).valueOrNull ?? Duration.zero;
    final engineDuration = ref.read(durationStreamProvider).valueOrNull;
    final duration = (engineDuration != null && engineDuration > Duration.zero)
        ? engineDuration
        : song.duration;

    var target = base + offset;
    if (target < Duration.zero) {
      target = Duration.zero;
    } else if (duration > Duration.zero && target > duration) {
      target = duration;
    }

    _seekTarget = target;
    _seekSongId = song.id;
    _sinceSeek
      ..reset()
      ..start();
    unawaited(ref.read(playbackControllerProvider.notifier).seekTo(target));
  }

  Future<void> _changeVolume({required bool up}) async {
    if (!mounted) {
      return;
    }
    final PlaybackSettings settings;
    try {
      settings = await ref.read(playbackSettingsProvider.future);
    } catch (_) {
      _showMessage('Could not read playback settings.');
      return;
    }
    if (!mounted) {
      return;
    }

    final step = stepVolume(
      current: settings.volume,
      up: up,
      fine: settings.fineVolumeControl,
      warningPercent: settings.loudVolumeWarningPercent,
      min: PlaybackSettings.minVolume,
      max: PlaybackSettings.maxVolume,
    );
    final error =
        await ref.read(settingsControllerProvider).updateVolume(step.volume);

    if (error != null) {
      _showMessage(error);
    } else if (step.blocked) {
      _showMessage(
        'Loud volume limit (${settings.loudVolumeWarningPercent}%). '
        'Use the volume control to go higher.',
      );
    } else {
      _showMessage('Volume ${(step.volume * 100).round()}%');
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 1),
        ),
      );
  }
}

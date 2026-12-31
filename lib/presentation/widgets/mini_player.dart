import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../providers/playback_providers.dart';
import '../screens/now_playing_screen.dart';
import 'marquee_text.dart';

class MiniPlayer extends ConsumerStatefulWidget {
  const MiniPlayer({
    super.key,
    this.onTap,
    this.onVerticalDragUpdate,
    this.onVerticalDragEnd,
  });

  final VoidCallback? onTap;
  final GestureDragUpdateCallback? onVerticalDragUpdate;
  final GestureDragEndCallback? onVerticalDragEnd;

  @override
  ConsumerState<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends ConsumerState<MiniPlayer>
    with SingleTickerProviderStateMixin {
  static const double _skipThreshold = 60.0;
  static const double _dismissThreshold = 52.0;
  static const double _maxOffsetX = 112.0;
  static const double _maxOffsetY = 88.0;
  static const double _velocityThreshold = 350.0;

  late final AnimationController _snapController;
  double _dragOffsetX = 0.0;
  double _dragOffsetY = 0.0;
  double _snapStartX = 0.0;
  double _snapStartY = 0.0;

  bool _isExpandDrag = false;
  bool _isDismissDrag = false;
  bool _skipHapticFired = false;
  bool _dismissHapticFired = false;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(_onSnapTick);
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _onSnapTick() {
    final t = Curves.easeOutCubic.transform(_snapController.value);
    setState(() {
      _dragOffsetX = _snapStartX * (1.0 - t);
      _dragOffsetY = _snapStartY * (1.0 - t);
    });
  }

  void _animateBack() {
    _snapStartX = _dragOffsetX;
    _snapStartY = _dragOffsetY;
    unawaited(_snapController.forward(from: 0.0));
  }

  void _openNowPlayingFallback() {
    final theme = Theme.of(context);
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: theme.colorScheme.surface,
        builder: (context) => const NowPlayingScreen(),
      ),
    );
  }

  void _handleHorizontalDragStart(DragStartDetails details) {
    _snapController.stop();
    _skipHapticFired = false;
  }

  void _handleHorizontalDragUpdate(DragUpdateDetails details) {
    final dx = details.primaryDelta ?? 0.0;
    setState(() {
      _dragOffsetX = (_dragOffsetX + dx).clamp(-_maxOffsetX, _maxOffsetX);
    });

    final crossed = _dragOffsetX.abs() >= _skipThreshold;
    if (crossed && !_skipHapticFired) {
      _skipHapticFired = true;
      unawaited(HapticFeedback.selectionClick());
    } else if (!crossed && _skipHapticFired) {
      _skipHapticFired = false;
    }
  }

  void _handleHorizontalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    final notifier = ref.read(playbackControllerProvider.notifier);

    if (_dragOffsetX >= _skipThreshold || velocity > _velocityThreshold) {
      unawaited(notifier.skipPrevious());
    } else if (_dragOffsetX <= -_skipThreshold ||
        velocity < -_velocityThreshold) {
      unawaited(notifier.skipNext());
    }

    _skipHapticFired = false;
    _animateBack();
  }

  void _handleHorizontalDragCancel() {
    _skipHapticFired = false;
    _animateBack();
  }

  void _handleVerticalDragStart(DragStartDetails details) {
    _snapController.stop();
    _isExpandDrag = false;
    _isDismissDrag = false;
    _dismissHapticFired = false;
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    final dy = details.primaryDelta ?? 0.0;

    if (!_isDismissDrag && (_isExpandDrag || dy < 0.0)) {
      _isExpandDrag = true;
      widget.onVerticalDragUpdate?.call(details);
      return;
    }

    if (_isDismissDrag || dy > 0.0) {
      _isDismissDrag = true;
      setState(() {
        _dragOffsetY = (_dragOffsetY + dy).clamp(0.0, _maxOffsetY);
      });

      final crossed = _dragOffsetY >= _dismissThreshold;
      if (crossed && !_dismissHapticFired) {
        _dismissHapticFired = true;
        unawaited(HapticFeedback.selectionClick());
      } else if (!crossed && _dismissHapticFired) {
        _dismissHapticFired = false;
      }
    }
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;

    if (_isExpandDrag) {
      _isExpandDrag = false;
      if (widget.onVerticalDragEnd != null) {
        widget.onVerticalDragEnd!(details);
      } else if (velocity < -100.0) {
        _openNowPlayingFallback();
      }
      return;
    }

    if (_isDismissDrag) {
      _isDismissDrag = false;
      _dismissHapticFired = false;
      if (_dragOffsetY >= _dismissThreshold || velocity > _velocityThreshold) {
        setState(() {
          _dragOffsetY = 0.0;
        });
        unawaited(ref.read(playbackControllerProvider.notifier).stop());
      } else {
        _animateBack();
      }
    }
  }

  void _handleVerticalDragCancel() {
    _isExpandDrag = false;
    _isDismissDrag = false;
    _dismissHapticFired = false;
    _animateBack();
  }

  @override
  Widget build(BuildContext context) {
    final queueAsync = ref.watch(playbackControllerProvider);
    final isPlaying = ref.watch(playingStreamProvider).valueOrNull ?? false;
    final isMixing = ref.watch(
      transitionStateProvider
          .select((s) => s.valueOrNull?.isCrossfading ?? false),
    );
    final isMixPaused = ref.watch(
      transitionStateProvider.select((s) => s.valueOrNull?.isPaused ?? false),
    );
    final incomingTitle = ref.watch(
      transitionStateProvider.select((s) => s.valueOrNull?.incomingTitle),
    );

    final queue = queueAsync.valueOrNull;
    final currentSong = queue?.currentSong;

    if (currentSong == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheSize = (52 * dpr).round();

    final skipProgress = (_dragOffsetX.abs() / _skipThreshold).clamp(0.0, 1.0);
    final dismissProgress = (_dragOffsetY / _dismissThreshold).clamp(0.0, 1.0);
    final cardOpacity = (1.0 - dismissProgress * 0.45).clamp(0.45, 1.0);

    final isDraggingRight = _dragOffsetX > 4.0;
    final isDraggingLeft = _dragOffsetX < -4.0;
    final isDraggingDown = _dragOffsetY > 4.0;

    final subtitleText = isMixing
        ? (isMixPaused
            ? 'Crossfade paused'
            : (incomingTitle != null ? 'Mixing → $incomingTitle' : 'Mixing…'))
        : currentSong.trackArtistId.value;

    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
      child: SizedBox(
        height: 68,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (isDraggingRight || isDraggingLeft || isDraggingDown)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isDraggingDown
                        ? theme.colorScheme.errorContainer
                            .withValues(alpha: 0.25 + 0.65 * dismissProgress)
                        : theme.colorScheme.primaryContainer
                            .withValues(alpha: 0.25 + 0.65 * skipProgress),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: isDraggingDown
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                PhosphorIconsFill.stop,
                                size: 18,
                                color: theme.colorScheme.onErrorContainer,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                dismissProgress >= 1.0
                                    ? 'Release to stop'
                                    : 'Swipe down to close',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: isDraggingRight
                                ? MainAxisAlignment.start
                                : MainAxisAlignment.end,
                            children: [
                              Icon(
                                isDraggingRight
                                    ? PhosphorIconsFill.skipBack
                                    : PhosphorIconsFill.skipForward,
                                size: 20 + (4 * skipProgress),
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            Transform.translate(
              offset: Offset(_dragOffsetX, _dragOffsetY),
              child: Opacity(
                opacity: cardOpacity,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onTap ?? _openNowPlayingFallback,
                  onVerticalDragStart: _handleVerticalDragStart,
                  onVerticalDragUpdate: _handleVerticalDragUpdate,
                  onVerticalDragEnd: _handleVerticalDragEnd,
                  onVerticalDragCancel: _handleVerticalDragCancel,
                  onHorizontalDragStart: _handleHorizontalDragStart,
                  onHorizontalDragUpdate: _handleHorizontalDragUpdate,
                  onHorizontalDragEnd: _handleHorizontalDragEnd,
                  onHorizontalDragCancel: _handleHorizontalDragCancel,
                  child: Container(
                    height: 68,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color:
                              theme.colorScheme.primary.withValues(alpha: 0.14),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: RepaintBoundary(
                            child: _MiniPlayerProgressBar(
                              fallbackDuration: currentSong.duration,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            const SizedBox(width: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: currentSong.coverArtPath != null
                                  ? Image.file(
                                      File(currentSong.coverArtPath!),
                                      width: 52,
                                      height: 52,
                                      fit: BoxFit.cover,
                                      cacheWidth: cacheSize,
                                      errorBuilder: (_, __, ___) =>
                                          _MiniPlayerArtFallback(theme: theme),
                                    )
                                  : _MiniPlayerArtFallback(theme: theme),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  RepaintBoundary(
                                    child: MarqueeText(
                                      text: currentSong.title,
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: theme
                                            .colorScheme.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 180),
                                    child: Align(
                                      key: ValueKey('$isMixing|$subtitleText'),
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        subtitleText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontWeight: isMixing
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                          color: isMixing
                                              ? theme.colorScheme.primary
                                              : theme.colorScheme
                                                  .onSecondaryContainer
                                                  .withValues(alpha: 0.8),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              transitionBuilder: (child, animation) =>
                                  ScaleTransition(
                                      scale: animation, child: child),
                              child: IconButton(
                                key: ValueKey(isPlaying),
                                icon: Icon(
                                  isPlaying
                                      ? PhosphorIconsFill.pause
                                      : PhosphorIconsFill.play,
                                ),
                                color: theme.colorScheme.onSecondaryContainer,
                                onPressed: () {
                                  unawaited(
                                    ref
                                        .read(
                                            playbackControllerProvider.notifier)
                                        .togglePlayPause(),
                                  );
                                },
                              ),
                            ),
                            IconButton(
                              icon: const Icon(PhosphorIconsFill.skipForward),
                              color: theme.colorScheme.onSecondaryContainer,
                              onPressed: () {
                                unawaited(
                                  ref
                                      .read(playbackControllerProvider.notifier)
                                      .skipNext(),
                                );
                              },
                            ),
                            const SizedBox(width: 6),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPlayerArtFallback extends StatelessWidget {
  const _MiniPlayerArtFallback({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        PhosphorIconsRegular.musicNotes,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _MiniPlayerProgressBar extends ConsumerWidget {
  const _MiniPlayerProgressBar({required this.fallbackDuration});

  final Duration fallbackDuration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position =
        ref.watch(positionStreamProvider).valueOrNull ?? Duration.zero;
    final engineDuration = ref.watch(durationStreamProvider).valueOrNull;
    final duration = (engineDuration != null && engineDuration > Duration.zero)
        ? engineDuration
        : fallbackDuration;

    final progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return LinearProgressIndicator(
      value: progress,
      minHeight: 3,
      backgroundColor: Colors.transparent,
      color: Theme.of(context).colorScheme.primary,
    );
  }
}

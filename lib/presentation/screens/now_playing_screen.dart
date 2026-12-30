import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../domain/entities/app_preferences.dart';
import '../../domain/entities/item_interaction.dart';
import '../../domain/entities/lyric_segment.dart';
import '../providers/app_preferences_provider.dart';
import '../providers/lyrics_provider.dart';
import '../providers/playback_providers.dart';
import '../providers/user_metrics_providers.dart';
import '../widgets/animated_interaction_button.dart';
import '../widgets/marquee_text.dart';
import '../widgets/queue_tab_strip.dart';
import 'queue_screen.dart';

class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({
    super.key,
    this.onClose,
    this.onVerticalDragUpdate,
    this.onVerticalDragEnd,
  });

  final VoidCallback? onClose;
  final GestureDragUpdateCallback? onVerticalDragUpdate;
  final GestureDragEndCallback? onVerticalDragEnd;

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen> {
  bool _showLyrics = false;
  bool _isFullScreen = false;

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _toggleFullScreen() {
    setState(() {
      _isFullScreen = !_isFullScreen;
    });
  }

  void _showSleepTimerDialog(BuildContext context, WidgetRef ref) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant
                      .withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Icon(
                  PhosphorIconsRegular.moon,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text(
                  'Sleep Timer',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('Stop playback automatically'),
              ),
              const Divider(),
              _TimerOption(label: '15 minutes', minutes: 15, ref: ref),
              _TimerOption(label: '30 minutes', minutes: 30, ref: ref),
              _TimerOption(label: '45 minutes', minutes: 45, ref: ref),
              _TimerOption(label: '60 minutes', minutes: 60, ref: ref),
              _TimerOption(label: 'Off', minutes: 0, ref: ref),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final queue = ref.watch(playbackControllerProvider).valueOrNull;
    final isPlaying = ref.watch(playingStreamProvider).valueOrNull ?? false;
    final sleepTimer = ref.watch(sleepTimerProvider).valueOrNull;
    final transition = ref.watch(transitionStateProvider).valueOrNull;

    final currentSong = queue?.currentSong;

    if (queue == null || currentSong == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.all(6.0),
            child: IconButton.filledTonal(
              icon: const Icon(PhosphorIconsRegular.caretDown, size: 20),
              tooltip: 'Minimize (Esc)',
              onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
            ),
          ),
        ),
        body: const Center(child: Text('No active playback')),
      );
    }

    final theme = Theme.of(context);
    final interactionAsync = ref.watch(itemInteractionProvider(
      (id: currentSong.id.value.toString(), type: ItemType.song),
    ));
    final interaction = interactionAsync.valueOrNull;

    final isMixing = transition != null && transition.isCrossfading;
    final mixingLabel = isMixing
        ? (transition.isPaused
            ? 'Crossfade paused'
            : (transition.incomingTitle != null
                ? 'Mixing into ${transition.incomingTitle}'
                : 'Mixing…'))
        : '';

    final appBar = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: widget.onVerticalDragUpdate,
      onVerticalDragEnd: widget.onVerticalDragEnd,
      child: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(6.0),
          child: IconButton.filledTonal(
            icon: const Icon(PhosphorIconsRegular.caretDown, size: 20),
            tooltip: 'Minimize (Esc)',
            onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
          ),
        ),
        title: Text(
          'Now Playing',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(PhosphorIconsRegular.moon),
                if (sleepTimer != null)
                  Positioned(
                    right: -10,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _formatDuration(sleepTimer),
                        style: TextStyle(
                          fontSize: 9,
                          color: theme.colorScheme.onPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: 'Sleep Timer',
            onPressed: () => _showSleepTimerDialog(context, ref),
          ),
          IconButton(
            icon: Icon(
              _showLyrics
                  ? PhosphorIconsRegular.image
                  : PhosphorIconsRegular.microphoneStage,
            ),
            tooltip: _showLyrics ? 'Show Cover' : 'Show Lyrics',
            onPressed: () {
              setState(() {
                _showLyrics = !_showLyrics;
                if (!_showLyrics) {
                  _isFullScreen = false;
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(PhosphorIconsRegular.listDashes),
            tooltip: 'Playback Queue',
            onPressed: () => unawaited(
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const QueueScreen()),
              ),
            ),
          ),
        ],
      ),
    );

    final coverWidget = RepaintBoundary(
      child: GestureDetector(
        onVerticalDragUpdate: widget.onVerticalDragUpdate,
        onVerticalDragEnd: widget.onVerticalDragEnd,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _showLyrics
              ? _LyricsView(
                  key: const ValueKey('lyrics'),
                  onToggleFullScreen: _toggleFullScreen,
                  isFullScreen: _isFullScreen,
                )
              : _CoverArtView(
                  key: const ValueKey('cover'),
                  coverArtPath: currentSong.coverArtPath,
                ),
        ),
      ),
    );

    final controlsWidget = RepaintBoundary(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RepaintBoundary(
                      child: MarqueeText(
                        text: currentSong.title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currentSong.trackArtistId.value,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedInteractionButton(
                    key: ValueKey('dislike_${currentSong.id.value}'),
                    icon: interaction == InteractionType.dislike
                        ? PhosphorIconsFill.heartBreak
                        : PhosphorIconsRegular.heartBreak,
                    color: interaction == InteractionType.dislike
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                    isActive: interaction == InteractionType.dislike,
                    showBurst: false,
                    onPressed: () => unawaited(
                      ref.read(userMetricsControllerProvider).toggleInteraction(
                            currentSong.id.value.toString(),
                            ItemType.song,
                            InteractionType.dislike,
                          ),
                    ),
                  ),
                  AnimatedInteractionButton(
                    key: ValueKey('like_${currentSong.id.value}'),
                    icon: interaction == InteractionType.like
                        ? PhosphorIconsFill.heart
                        : PhosphorIconsRegular.heart,
                    color: interaction == InteractionType.like
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                    isActive: interaction == InteractionType.like,
                    showBurst: true,
                    onPressed: () => unawaited(
                      ref.read(userMetricsControllerProvider).toggleInteraction(
                            currentSong.id.value.toString(),
                            ItemType.song,
                            InteractionType.like,
                          ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(
            height: 32,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: isMixing
                    ? Container(
                        key: ValueKey(mixingLabel),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer
                              .withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIconsRegular.waveSine,
                              size: 14,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                mixingLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
          _PlaybackProgress(fallbackDuration: currentSong.duration),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: const Icon(PhosphorIconsRegular.shuffle),
                color: queue.shuffleEnabled
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
                onPressed: () => unawaited(
                  ref.read(playbackControllerProvider.notifier).toggleShuffle(),
                ),
              ),
              IconButton(
                icon: const Icon(PhosphorIconsFill.skipBack),
                iconSize: 40,
                color: theme.colorScheme.onSurface,
                onPressed: () => unawaited(
                  ref.read(playbackControllerProvider.notifier).skipPrevious(),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primaryContainer,
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: IconButton(
                  padding: const EdgeInsets.all(20),
                  iconSize: 40,
                  color: theme.colorScheme.onPrimaryContainer,
                  onPressed: () => unawaited(
                    ref
                        .read(playbackControllerProvider.notifier)
                        .togglePlayPause(),
                  ),
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) => RotationTransition(
                      turns: Tween<double>(begin: 0.8, end: 1.0).animate(anim),
                      child: ScaleTransition(scale: anim, child: child),
                    ),
                    child: Icon(
                      isPlaying
                          ? PhosphorIconsFill.pause
                          : PhosphorIconsFill.play,
                      key: ValueKey(isPlaying),
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(PhosphorIconsFill.skipForward),
                iconSize: 40,
                color: theme.colorScheme.onSurface,
                onPressed: () => unawaited(
                  ref.read(playbackControllerProvider.notifier).skipNext(),
                ),
              ),
              IconButton(
                icon: Icon(
                  queue.repeatMode == RepeatMode.one
                      ? PhosphorIconsRegular.repeatOnce
                      : PhosphorIconsRegular.repeat,
                ),
                color: queue.repeatMode != RepeatMode.off
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
                onPressed: () => unawaited(
                  ref
                      .read(playbackControllerProvider.notifier)
                      .toggleRepeatMode(),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              theme.colorScheme.surface,
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > constraints.maxHeight ||
                  constraints.maxWidth > 800;

              if (isWide) {
                return Column(
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOutCubic,
                      child: _isFullScreen
                          ? const SizedBox(width: double.infinity, height: 0)
                          : Column(
                              children: [
                                appBar,
                                const QueueTabStrip(),
                              ],
                            ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            flex: _isFullScreen ? 2 : 1,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                32,
                                0,
                                _isFullScreen ? 32 : 16,
                                32,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 520),
                                  child: coverWidget,
                                ),
                              ),
                            ),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeInOutCubic,
                            child: _isFullScreen
                                ? const SizedBox(width: 0)
                                : SizedBox(
                                    width: (constraints.maxWidth / 2)
                                        .clamp(300.0, 560.0),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        0,
                                        32,
                                        32,
                                      ),
                                      child: controlsWidget,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              } else {
                return Column(
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOutCubic,
                      child: _isFullScreen
                          ? const SizedBox(width: double.infinity, height: 0)
                          : Column(
                              children: [
                                appBar,
                                const QueueTabStrip(),
                              ],
                            ),
                    ),
                    Expanded(
                      child: AnimatedPadding(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOutCubic,
                        padding: EdgeInsets.symmetric(
                          horizontal: _isFullScreen ? 16.0 : 32.0,
                        ),
                        child: coverWidget,
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOutCubic,
                      child: _isFullScreen
                          ? const SizedBox(width: double.infinity, height: 0)
                          : Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 32.0),
                              child: Column(
                                children: [
                                  const SizedBox(height: 40),
                                  controlsWidget,
                                  const SizedBox(height: 32),
                                ],
                              ),
                            ),
                    ),
                  ],
                );
              }
            },
          ),
        ),
      ),
    );
  }
}

class _PlaybackProgress extends ConsumerStatefulWidget {
  const _PlaybackProgress({required this.fallbackDuration});

  final Duration fallbackDuration;

  @override
  ConsumerState<_PlaybackProgress> createState() => _PlaybackProgressState();
}

class _PlaybackProgressState extends ConsumerState<_PlaybackProgress> {
  final ValueNotifier<double?> _dragValueMs = ValueNotifier<double?>(null);

  @override
  void dispose() {
    _dragValueMs.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final position =
        ref.watch(positionStreamProvider).valueOrNull ?? Duration.zero;
    final engineDuration = ref.watch(durationStreamProvider).valueOrNull;
    final effectiveDuration =
        (engineDuration != null && engineDuration > Duration.zero)
            ? engineDuration
            : widget.fallbackDuration;

    final maxMs = effectiveDuration.inMilliseconds.toDouble();
    final canSeek = maxMs > 0.0;

    return RepaintBoundary(
      child: ValueListenableBuilder<double?>(
        valueListenable: _dragValueMs,
        builder: (context, dragMs, _) {
          final displayMs =
              (dragMs ?? position.inMilliseconds.toDouble()).clamp(0.0, maxMs);
          final displayDuration = Duration(milliseconds: displayMs.round());

          return Column(
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 6,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 8),
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 16),
                  activeTrackColor: theme.colorScheme.primary,
                  inactiveTrackColor:
                      theme.colorScheme.primary.withValues(alpha: 0.2),
                  thumbColor: theme.colorScheme.primary,
                ),
                child: Slider(
                  value: displayMs,
                  max: canSeek ? maxMs : 1.0,
                  onChangeStart: canSeek
                      ? (value) {
                          _dragValueMs.value = value;
                        }
                      : null,
                  onChanged: canSeek
                      ? (value) {
                          _dragValueMs.value = value;
                        }
                      : null,
                  onChangeEnd: canSeek
                      ? (value) {
                          _dragValueMs.value = null;
                          unawaited(
                            ref
                                .read(playbackControllerProvider.notifier)
                                .seekTo(
                                  Duration(milliseconds: value.round()),
                                ),
                          );
                        }
                      : null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(displayDuration),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _formatDuration(effectiveDuration),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TimerOption extends StatelessWidget {
  const _TimerOption({
    required this.label,
    required this.minutes,
    required this.ref,
  });

  final String label;
  final int minutes;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      onTap: () {
        unawaited(
          ref.read(playbackControllerProvider.notifier).setSleepTimer(
                minutes > 0 ? Duration(minutes: minutes) : null,
              ),
        );
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              minutes > 0
                  ? 'Sleep timer set for $minutes minutes'
                  : 'Sleep timer disabled',
            ),
          ),
        );
      },
    );
  }
}

class _CoverArtView extends StatelessWidget {
  const _CoverArtView({super.key, this.coverArtPath});

  final String? coverArtPath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final logicalSize = constraints.maxWidth.isFinite
            ? constraints.maxWidth.clamp(160.0, 420.0)
            : 320.0;
        final cacheSize = (logicalSize * dpr).round();

        return AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: theme.colorScheme.surfaceContainerHighest,
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.22),
                  blurRadius: 24,
                  spreadRadius: 2,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: coverArtPath != null
                ? Image.file(
                    File(coverArtPath!),
                    fit: BoxFit.cover,
                    cacheWidth: cacheSize,
                    errorBuilder: (_, __, ___) => Icon(
                      PhosphorIconsRegular.musicNotes,
                      size: 100,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                : Icon(
                    PhosphorIconsRegular.musicNotes,
                    size: 100,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
          ),
        );
      },
    );
  }
}

class _LyricsView extends ConsumerStatefulWidget {
  const _LyricsView({
    super.key,
    required this.onToggleFullScreen,
    required this.isFullScreen,
  });

  final VoidCallback onToggleFullScreen;
  final bool isFullScreen;

  @override
  ConsumerState<_LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends ConsumerState<_LyricsView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prefs = ref.watch(appPreferencesProvider);
    final lines = ref.watch(lyricsProvider).valueOrNull ?? const [];
    final currentIndex = ref.watch(currentLyricIndexProvider);
    final activeSegment = ref.watch(currentLyricSegmentProvider);

    final double itemExtent = switch (prefs.lyricsFontSize) {
      LyricsFontSize.small => 100.0,
      LyricsFontSize.medium => 120.0,
      LyricsFontSize.large => 150.0,
      LyricsFontSize.extraLarge => 180.0,
    };

    ref.listen<int>(currentLyricIndexProvider, (previous, next) {
      if (previous != next &&
          next >= 0 &&
          next < lines.length &&
          _scrollController.hasClients) {
        final targetOffset = next * itemExtent;
        final maxOffset = _scrollController.position.maxScrollExtent;
        final offset = targetOffset.clamp(0.0, maxOffset);

        unawaited(
          _scrollController.animateTo(
            offset,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          ),
        );
      }
    });

    final isPlainText = lines.isNotEmpty &&
        lines.every((l) => l.lineTimestamp == Duration.zero);

    final isEco = prefs.performanceProfile == PerformanceProfile.eco;
    final blurEnabled = prefs.lyricsBlurEnabled && !isEco;

    final textAlign = switch (prefs.lyricsAlignment) {
      LyricsAlignment.left => TextAlign.left,
      LyricsAlignment.center => TextAlign.center,
      LyricsAlignment.right => TextAlign.right,
      LyricsAlignment.justify => TextAlign.justify,
    };

    final wrapAlignment = switch (prefs.lyricsAlignment) {
      LyricsAlignment.left => WrapAlignment.start,
      LyricsAlignment.center => WrapAlignment.center,
      LyricsAlignment.right => WrapAlignment.end,
      LyricsAlignment.justify => WrapAlignment.spaceBetween,
    };

    final crossAxisAlignment = switch (prefs.lyricsAlignment) {
      LyricsAlignment.left => CrossAxisAlignment.start,
      LyricsAlignment.center => CrossAxisAlignment.center,
      LyricsAlignment.right => CrossAxisAlignment.end,
      LyricsAlignment.justify => CrossAxisAlignment.stretch,
    };

    final baseFontSize = switch (prefs.lyricsFontSize) {
      LyricsFontSize.small => 16.0,
      LyricsFontSize.medium => 20.0,
      LyricsFontSize.large => 24.0,
      LyricsFontSize.extraLarge => 28.0,
    };

    if (lines.isEmpty) {
      return GestureDetector(
        onTap: widget.onToggleFullScreen,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.5),
          ),
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  PhosphorIconsRegular.microphoneStage,
                  size: 48,
                  color: theme.colorScheme.primary.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 16),
                Text(
                  'No lyrics found.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final verticalPadding = (constraints.maxHeight - itemExtent) / 2;

        return Stack(
          children: [
            GestureDetector(
              onTap: widget.onToggleFullScreen,
              behavior: HitTestBehavior.translucent,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.3),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ListView.builder(
                  key: const PageStorageKey('lyrics_list'),
                  controller: _scrollController,
                  itemCount: lines.length,
                  itemExtent: isPlainText ? null : itemExtent,
                  padding: EdgeInsets.symmetric(
                    vertical: isPlainText
                        ? 32.0
                        : (verticalPadding > 0 ? verticalPadding : 32.0),
                  ),
                  itemBuilder: (context, index) {
                    final line = lines[index];

                    final isActive = isPlainText ? true : index == currentIndex;
                    final distance =
                        isPlainText ? 0 : (index - currentIndex).abs();
                    final currentLineActiveSegment =
                        isActive ? activeSegment : null;

                    final double blurSigma = (blurEnabled && !isPlainText)
                        ? (isActive ? 0.0 : (distance * 0.8).clamp(0.0, 3.0))
                        : 0.0;
                    final double opacity = isActive
                        ? 1.0
                        : (1.0 - (distance * 0.18)).clamp(0.25, 0.75);

                    final useWordSync = prefs.lyricsHighlightWords &&
                        line.segments.length > 1 &&
                        !isPlainText;

                    final lyricText = useWordSync
                        ? Wrap(
                            alignment: wrapAlignment,
                            spacing: 5,
                            runSpacing: 8,
                            children: [
                              for (var i = 0; i < line.segments.length; i++)
                                _LyricSegmentChip(
                                  segment: line.segments[i],
                                  isActive: currentLineActiveSegment ==
                                      line.segments[i],
                                  theme: theme,
                                  fontSize: baseFontSize,
                                ),
                            ],
                          )
                        : Text(
                            line.fullText,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isActive
                                  ? theme.colorScheme.onPrimaryContainer
                                  : theme.colorScheme.onSurface
                                      .withValues(alpha: 0.5),
                              fontSize: baseFontSize,
                              height: 1.4,
                            ),
                            textAlign: textAlign,
                          );

                    Widget lineContent = Center(child: lyricText);

                    if (blurSigma > 0.0) {
                      lineContent = ImageFiltered(
                        imageFilter: ImageFilter.blur(
                          sigmaX: blurSigma,
                          sigmaY: blurSigma,
                        ),
                        child: lineContent,
                      );
                    }

                    return GestureDetector(
                      onTap: isPlainText
                          ? null
                          : () {
                              unawaited(
                                ref
                                    .read(playbackControllerProvider.notifier)
                                    .seekTo(line.lineTimestamp),
                              );
                            },
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 250),
                        opacity: opacity,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            vertical: isPlainText ? 4 : 8,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: (isActive && !isPlainText)
                                ? theme.colorScheme.primaryContainer
                                    .withValues(alpha: 0.35)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: crossAxisAlignment,
                            children: [lineContent],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: Icon(
                  widget.isFullScreen
                      ? PhosphorIconsRegular.cornersIn
                      : PhosphorIconsRegular.cornersOut,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                tooltip:
                    widget.isFullScreen ? 'Exit Full Screen' : 'Full Screen',
                onPressed: widget.onToggleFullScreen,
              ),
            ),
            if (!isPlainText)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOutCubic,
                bottom: widget.isFullScreen ? 16 : -70,
                right: 16,
                child: const _OffsetControls(),
              ),
          ],
        );
      },
    );
  }
}

class _LyricSegmentChip extends StatelessWidget {
  const _LyricSegmentChip({
    required this.segment,
    required this.isActive,
    required this.theme,
    required this.fontSize,
  });

  final LyricSegment segment;
  final bool isActive;
  final ThemeData theme;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return AnimatedDefaultTextStyle(
      duration: const Duration(milliseconds: 150),
      style: theme.textTheme.bodyLarge!.copyWith(
        fontWeight: FontWeight.w700,
        color: isActive
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurface.withValues(alpha: 0.5),
        fontSize: fontSize,
        height: 2.0,
      ),
      child: Text(segment.text),
    );
  }
}

class _OffsetControls extends ConsumerWidget {
  const _OffsetControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offset = ref.watch(lyricOffsetProvider);
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(32),
      elevation: 6,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(PhosphorIconsRegular.caretDoubleLeft, size: 16),
              tooltip: 'Delay -1.0s',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                final current = ref.read(lyricOffsetProvider);
                if (current > -5000) {
                  ref
                      .read(lyricOffsetProvider.notifier)
                      .updateOffset((current - 1000).clamp(-5000, 5000));
                }
              },
            ),
            IconButton(
              icon: const Icon(PhosphorIconsRegular.minus, size: 16),
              tooltip: 'Delay -0.1s',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                final current = ref.read(lyricOffsetProvider);
                if (current > -5000) {
                  ref
                      .read(lyricOffsetProvider.notifier)
                      .updateOffset((current - 100).clamp(-5000, 5000));
                }
              },
            ),
            InkWell(
              onTap: () =>
                  ref.read(lyricOffsetProvider.notifier).updateOffset(0),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                child: Text(
                  '${offset > 0 ? '+' : ''}${(offset / 1000).toStringAsFixed(1)}s',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight: FontWeight.bold,
                    color: offset == 0
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(PhosphorIconsRegular.plus, size: 16),
              tooltip: 'Advance +0.1s',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                final current = ref.read(lyricOffsetProvider);
                if (current < 5000) {
                  ref
                      .read(lyricOffsetProvider.notifier)
                      .updateOffset((current + 100).clamp(-5000, 5000));
                }
              },
            ),
            IconButton(
              icon: const Icon(PhosphorIconsRegular.caretDoubleRight, size: 16),
              tooltip: 'Advance +1.0s',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                final current = ref.read(lyricOffsetProvider);
                if (current < 5000) {
                  ref
                      .read(lyricOffsetProvider.notifier)
                      .updateOffset((current + 1000).clamp(-5000, 5000));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

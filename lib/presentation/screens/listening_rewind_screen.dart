import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../domain/entities/app_preferences.dart';
import '../../domain/entities/listening_stats.dart';
import '../../domain/entities/queue_source.dart';
import '../../domain/entities/song.dart';
import '../providers/app_preferences_provider.dart';
import '../providers/listening_stats_providers.dart';
import '../providers/playback_providers.dart';
import '../theme/nexo_tokens.dart';
import '../widgets/soft_card.dart';

class ListeningRewindScreen extends ConsumerStatefulWidget {
  const ListeningRewindScreen({
    super.key,
    required this.period,
  });

  final ListeningRewindPeriod period;

  @override
  ConsumerState<ListeningRewindScreen> createState() =>
      _ListeningRewindScreenState();
}

class _ListeningRewindScreenState extends ConsumerState<ListeningRewindScreen> {
  static const Duration _slideDuration = Duration(seconds: 6);
  static const Duration _tickInterval = Duration(milliseconds: 50);

  final PageController _pageController = PageController();
  final FocusNode _focusNode = FocusNode(debugLabel: 'ListeningRewind');
  final ValueNotifier<double> _slideProgress = ValueNotifier<double>(0.0);

  Timer? _autoTimer;
  int _currentIndex = 0;
  int _slideCount = 1;
  bool _isPaused = false;
  bool _autoAdvance = true;
  bool _isSavingPlaylist = false;
  int _elapsedMs = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final profile = ref.read(
      appPreferencesProvider.select((p) => p.performanceProfile),
    );
    final shouldAutoAdvance =
        !disableAnimations && profile != PerformanceProfile.eco;
    if (shouldAutoAdvance != _autoAdvance) {
      _autoAdvance = shouldAutoAdvance;
      _syncTimer();
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _slideProgress.dispose();
    _pageController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _syncTimer() {
    _autoTimer?.cancel();
    _autoTimer = null;

    if (!_autoAdvance ||
        _isPaused ||
        _slideCount <= 1 ||
        _currentIndex >= _slideCount - 1) {
      if (!_autoAdvance || _currentIndex >= _slideCount - 1) {
        _slideProgress.value = 1.0;
      }
      return;
    }

    _autoTimer = Timer.periodic(_tickInterval, (_) {
      if (!mounted || _isPaused) {
        return;
      }
      _elapsedMs += _tickInterval.inMilliseconds;
      final ratio =
          (_elapsedMs / _slideDuration.inMilliseconds).clamp(0.0, 1.0);
      _slideProgress.value = ratio;
      if (ratio >= 1.0) {
        _goTo(_currentIndex + 1);
      }
    });
  }

  void _goTo(int index) {
    if (index < 0 || index >= _slideCount || index == _currentIndex) {
      return;
    }
    _elapsedMs = 0;
    _slideProgress.value = _autoAdvance ? 0.0 : 1.0;
    if (_pageController.hasClients) {
      if (_autoAdvance) {
        unawaited(
          _pageController.animateToPage(
            index,
            duration: NexoTokens.animDurationNormal,
            curve: NexoTokens.defaultCurve,
          ),
        );
      } else {
        _pageController.jumpToPage(index);
      }
    }
    setState(() => _currentIndex = index);
    _syncTimer();
  }

  void _onPageChanged(int index) {
    if (index == _currentIndex) {
      return;
    }
    _elapsedMs = 0;
    _slideProgress.value = _autoAdvance ? 0.0 : 1.0;
    setState(() => _currentIndex = index);
    _syncTimer();
  }

  void _setPaused(bool paused) {
    if (_isPaused == paused) {
      return;
    }
    setState(() => _isPaused = paused);
    _syncTimer();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      _setPaused(!_isPaused);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _goTo(_currentIndex - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _goTo(_currentIndex + 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _playTopTracks(List<Song> songs) async {
    if (songs.isEmpty) {
      return;
    }
    final error = await ref.read(playbackControllerProvider.notifier).playSongs(
          queueIdStr:
              'rewind_${widget.period.name}_${DateTime.now().millisecondsSinceEpoch}',
          songs: songs,
          startIndex: 0,
          source: const ManualQueueSource(),
        );
    if (!mounted) {
      return;
    }
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Playing Rewind top tracks')),
      );
    }
  }

  Future<void> _savePlaylist(List<Song> songs) async {
    if (songs.isEmpty || _isSavingPlaylist) {
      return;
    }
    setState(() => _isSavingPlaylist = true);
    final label = _periodName(widget.period);
    final name = 'Rewind · $label';
    final res = await ref
        .read(statsActionsControllerProvider)
        .saveTracksAsPlaylist(name: name, songs: songs);
    if (!mounted) {
      return;
    }
    setState(() => _isSavingPlaylist = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.error ?? 'Saved playlist "${res.playlist?.name ?? name}"',
        ),
      ),
    );
  }

  List<_RewindSlideData> _buildSlides(ListeningRewind rewind) {
    final summary = rewind.summary;
    final yearDetails = rewind.yearDetails;
    final topSongs = summary.topSongs.map((s) => s.song).toList();

    final slides = <_RewindSlideData>[
      _RewindSlideData(
        kind: _SlideKind.intro,
        background: const Color(0xFF1E2235),
        accent: const Color(0xFF8EA6FF),
        onBackground: Colors.white,
        rewind: rewind,
      ),
      if (yearDetails?.firstPlay != null)
        _RewindSlideData(
          kind: _SlideKind.firstPlay,
          background: const Color(0xFF1F2B27),
          accent: const Color(0xFF7DE2B8),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      _RewindSlideData(
        kind: _SlideKind.totalTime,
        background: const Color(0xFF2D1E1B),
        accent: const Color(0xFFFF8A65),
        onBackground: Colors.white,
        rewind: rewind,
      ),
      if (widget.period == ListeningRewindPeriod.year &&
          summary.monthlyTotals.length >= 2)
        _RewindSlideData(
          kind: _SlideKind.monthly,
          background: const Color(0xFF251F33),
          accent: const Color(0xFFCBB2FF),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      if (rewind.discoveredArtists.isNotEmpty)
        _RewindSlideData(
          kind: _SlideKind.discoveries,
          background: const Color(0xFF192B33),
          accent: const Color(0xFF7DD3FC),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      if (summary.topArtists.length >= 2)
        _RewindSlideData(
          kind: _SlideKind.topArtists,
          background: const Color(0xFF2B2318),
          accent: const Color(0xFFFFCB2F),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      if (summary.topArtists.isNotEmpty)
        _RewindSlideData(
          kind: _SlideKind.topArtistSpotlight,
          background: const Color(0xFF311B27),
          accent: const Color(0xFFFFB4CB),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      if (yearDetails?.loyalArtist != null && yearDetails!.loyalArtistDays > 1)
        _RewindSlideData(
          kind: _SlideKind.loyalArtist,
          background: const Color(0xFF202A1E),
          accent: const Color(0xFFA7F3D0),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      if (summary.topSongs.length >= 2)
        _RewindSlideData(
          kind: _SlideKind.topSongs,
          background: const Color(0xFF1D2430),
          accent: const Color(0xFF93C5FD),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      if (summary.topSongs.isNotEmpty)
        _RewindSlideData(
          kind: _SlideKind.topSongSpotlight,
          background: const Color(0xFF2D1922),
          accent: const Color(0xFFFDA4AF),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      if (rewind.replay != null)
        _RewindSlideData(
          kind: _SlideKind.replay,
          background: const Color(0xFF2B2214),
          accent: const Color(0xFFFDE047),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      if (summary.topAlbums.isNotEmpty)
        _RewindSlideData(
          kind: _SlideKind.topAlbum,
          background: const Color(0xFF22252A),
          accent: const Color(0xFFD1D5DB),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      if (summary.favoriteWeekday != null)
        _RewindSlideData(
          kind: _SlideKind.rhythm,
          background: const Color(0xFF1C292B),
          accent: const Color(0xFF5EEAD4),
          onBackground: Colors.white,
          rewind: rewind,
        ),
      _RewindSlideData(
        kind: _SlideKind.closing,
        background: const Color(0xFF191B24),
        accent: const Color(0xFFFF6A3D),
        onBackground: Colors.white,
        rewind: rewind,
        topTracksForActions: topSongs.take(20).toList(),
      ),
    ];

    return slides;
  }

  @override
  Widget build(BuildContext context) {
    final rewindAsync = ref.watch(listeningRewindProvider(widget.period));

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Scaffold(
        backgroundColor: const Color(0xFF14161F),
        body: rewindAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
          error: (err, _) => SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      PhosphorIconsRegular.warning,
                      color: Colors.orange,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      err.toString(),
                      style: const TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          data: (rewind) {
            if (rewind.isEmpty) {
              return SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white54,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Keep listening to unlock this Rewind.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          child: const Text('Back'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final slides = _buildSlides(rewind);
            if (_slideCount != slides.length) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) {
                  return;
                }
                setState(() {
                  _slideCount = slides.length;
                  if (_currentIndex >= _slideCount) {
                    _currentIndex = _slideCount - 1;
                  }
                });
                _syncTimer();
              });
            }

            final activeSlide =
                slides[_currentIndex.clamp(0, slides.length - 1)];

            return AnimatedContainer(
              duration:
                  _autoAdvance ? NexoTokens.animDurationNormal : Duration.zero,
              color: activeSlide.background,
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final showSideArrows = constraints.maxWidth >= 700;
                    return Stack(
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTapUp: (details) {
                            final third = constraints.maxWidth / 3;
                            if (details.localPosition.dx < third) {
                              _goTo(_currentIndex - 1);
                            } else {
                              _goTo(_currentIndex + 1);
                            }
                          },
                          onLongPressStart: (_) => _setPaused(true),
                          onLongPressEnd: (_) => _setPaused(false),
                          onLongPressCancel: () => _setPaused(false),
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: slides.length,
                            onPageChanged: _onPageChanged,
                            itemBuilder: (context, index) {
                              final slide = slides[index];
                              return _RewindSlideBody(
                                data: slide,
                                period: widget.period,
                                isSavingPlaylist: _isSavingPlaylist,
                                onPlayTopTracks: () => unawaited(
                                    _playTopTracks(slide.topTracksForActions)),
                                onSavePlaylist: () => unawaited(
                                    _savePlaylist(slide.topTracksForActions)),
                              );
                            },
                          ),
                        ),
                        // Top segmented progress + close row.
                        Positioned(
                          top: 8,
                          left: 16,
                          right: 12,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RepaintBoundary(
                                child: SizedBox(
                                  height: 4,
                                  width: double.infinity,
                                  child: CustomPaint(
                                    painter: _RewindProgressPainter(
                                      count: slides.length,
                                      currentIndex: _currentIndex,
                                      progress: _slideProgress,
                                      color: activeSlide.onBackground,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text(
                                    _periodName(widget.period),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: activeSlide.onBackground
                                              .withValues(alpha: 0.78),
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  if (_isPaused) ...[
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.pause_rounded,
                                      size: 14,
                                      color: activeSlide.accent,
                                    ),
                                  ],
                                  const Spacer(),
                                  if (_autoAdvance &&
                                      _currentIndex < slides.length - 1)
                                    IconButton(
                                      tooltip: _isPaused ? 'Resume' : 'Pause',
                                      onPressed: () => _setPaused(!_isPaused),
                                      icon: Icon(
                                        _isPaused
                                            ? Icons.play_arrow_rounded
                                            : Icons.pause_rounded,
                                        color: activeSlide.onBackground,
                                      ),
                                    ),
                                  IconButton(
                                    tooltip: 'Close',
                                    onPressed: () =>
                                        Navigator.of(context).maybePop(),
                                    icon: Icon(
                                      Icons.close_rounded,
                                      color: activeSlide.onBackground,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (showSideArrows && _currentIndex > 0)
                          Positioned(
                            left: 12,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: IconButton.filledTonal(
                                tooltip: 'Previous slide',
                                onPressed: () => _goTo(_currentIndex - 1),
                                icon: const Icon(Icons.chevron_left_rounded),
                              ),
                            ),
                          ),
                        if (showSideArrows && _currentIndex < slides.length - 1)
                          Positioned(
                            right: 12,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: IconButton.filledTonal(
                                tooltip: 'Next slide',
                                onPressed: () => _goTo(_currentIndex + 1),
                                icon: const Icon(Icons.chevron_right_rounded),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RewindProgressPainter extends CustomPainter {
  _RewindProgressPainter({
    required this.count,
    required this.currentIndex,
    required this.progress,
    required this.color,
  }) : super(repaint: progress);

  final int count;
  final int currentIndex;
  final ValueNotifier<double> progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (count <= 0) {
      return;
    }
    const gap = 4.0;
    final segWidth = (size.width - gap * (count - 1)) / count;
    if (segWidth <= 0) {
      return;
    }
    final radius = Radius.circular(size.height / 2);
    final trackPaint = Paint()..color = color.withValues(alpha: 0.25);
    final fillPaint = Paint()..color = color;

    for (var i = 0; i < count; i++) {
      final left = i * (segWidth + gap);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, 0, segWidth, size.height),
          radius,
        ),
        trackPaint,
      );

      final fillFraction = i < currentIndex
          ? 1.0
          : (i == currentIndex ? progress.value.clamp(0.0, 1.0) : 0.0);
      if (fillFraction > 0) {
        final w = math.max(size.height, segWidth * fillFraction);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, 0, math.min(w, segWidth), size.height),
            radius,
          ),
          fillPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RewindProgressPainter oldDelegate) {
    return oldDelegate.count != count ||
        oldDelegate.currentIndex != currentIndex ||
        oldDelegate.color != color ||
        oldDelegate.progress != progress;
  }
}

enum _SlideKind {
  intro,
  firstPlay,
  totalTime,
  monthly,
  discoveries,
  topArtists,
  topArtistSpotlight,
  loyalArtist,
  topSongs,
  topSongSpotlight,
  replay,
  topAlbum,
  rhythm,
  closing,
}

final class _RewindSlideData {
  const _RewindSlideData({
    required this.kind,
    required this.background,
    required this.accent,
    required this.onBackground,
    required this.rewind,
    this.topTracksForActions = const [],
  });

  final _SlideKind kind;
  final Color background;
  final Color accent;
  final Color onBackground;
  final ListeningRewind rewind;
  final List<Song> topTracksForActions;
}

class _RewindSlideBody extends StatelessWidget {
  const _RewindSlideBody({
    required this.data,
    required this.period,
    required this.isSavingPlaylist,
    required this.onPlayTopTracks,
    required this.onSavePlaylist,
  });

  final _RewindSlideData data;
  final ListeningRewindPeriod period;
  final bool isSavingPlaylist;
  final VoidCallback onPlayTopTracks;
  final VoidCallback onSavePlaylist;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            child: _buildSlideContent(context),
          ),
        ),
      ),
    );
  }

  Widget _buildSlideContent(BuildContext context) {
    final rewind = data.rewind;
    final summary = rewind.summary;
    final textTheme = Theme.of(context).textTheme;
    final fg = data.onBackground;
    final accent = data.accent;

    switch (data.kind) {
      case _SlideKind.intro:
        final covers = rewind.coverArtPaths.take(4).toList();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _periodBadge(period),
              style: textTheme.displayLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: accent,
                height: 0.95,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              period == ListeningRewindPeriod.year
                  ? 'Your ${DateTime.now().year} Listening Rewind'
                  : 'Your ${_periodName(period)} Rewind',
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'A look back at the songs, artists, and moments that defined your offline listening.',
              style: textTheme.bodyLarge?.copyWith(
                color: fg.withValues(alpha: 0.78),
              ),
            ),
            if (covers.isNotEmpty) ...[
              const SizedBox(height: 28),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final path in covers)
                    _RewindArtwork(
                      path: path,
                      size: 108,
                      borderRadius: 16,
                      fallbackColor: accent.withValues(alpha: 0.2),
                      iconColor: accent,
                    ),
                ],
              ),
            ],
          ],
        );

      case _SlideKind.firstPlay:
        final first = rewind.yearDetails!.firstPlay!;
        final localDate = first.playedAtUtc.toLocal();
        return _SpotlightLayout(
          eyebrow: 'HOW THE YEAR STARTED',
          title: 'Your first song of ${localDate.year}',
          subtitle: '${first.song.title} — ${first.song.trackArtistId.value}',
          caption: 'First heard on ${_shortDate(localDate)}',
          coverPath: first.song.coverArtPath,
          accent: accent,
          fg: fg,
        );

      case _SlideKind.totalTime:
        final change = summary.changePercent;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Eyebrow('TOTAL LISTENING', accent),
            const SizedBox(height: 8),
            Text(
              _formatDurationLong(summary.totalDuration),
              style: textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: fg,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Across ${summary.totalPlays} plays and ${summary.uniqueSongsCount} unique tracks.',
              style: textTheme.titleMedium?.copyWith(
                color: fg.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _StatPill(
                  label:
                      '${summary.activeDaysCount} active ${summary.activeDaysCount == 1 ? 'day' : 'days'} (${summary.activeDaySharePercent}%)',
                  accent: accent,
                  fg: fg,
                ),
                _StatPill(
                  label: '${summary.longestStreakDays}-day longest streak',
                  accent: accent,
                  fg: fg,
                ),
                if (change != null)
                  _StatPill(
                    label:
                        '${change >= 0 ? '+' : ''}$change% vs previous period',
                    accent: accent,
                    fg: fg,
                  ),
              ],
            ),
          ],
        );

      case _SlideKind.monthly:
        final months = summary.monthlyTotals.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));
        final maxMs =
            months.map((e) => e.value.inMilliseconds).fold<int>(0, math.max);
        final biggest = summary.biggestMonth;
        final monthlyWinners =
            rewind.yearDetails?.monthlyTopArtists ?? const {};

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Eyebrow('MONTH BY MONTH', accent),
            const SizedBox(height: 6),
            if (biggest != null)
              Text(
                '${_fullMonth(biggest)} was your biggest month',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            const SizedBox(height: 16),
            for (final entry in months)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text(
                        _shortMonth(entry.key),
                        style: textTheme.labelMedium?.copyWith(
                          color: fg.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: fg.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: AlignmentDirectional.centerStart,
                        child: FractionallySizedBox(
                          widthFactor: maxMs <= 0
                              ? 0.0
                              : (entry.value.inMilliseconds / maxMs)
                                  .clamp(0.06, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: entry.key == biggest
                                  ? accent
                                  : accent.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 112,
                      child: Text(
                        monthlyWinners[entry.key]?.name ??
                            _formatDurationShort(entry.value),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: textTheme.bodySmall?.copyWith(
                          color: fg.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );

      case _SlideKind.discoveries:
        final discovered = rewind.discoveredArtists.take(5).toList();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Eyebrow('NEW DISCOVERIES', accent),
            const SizedBox(height: 6),
            Text(
              'You explored ${rewind.discoveredArtists.length} new ${rewind.discoveredArtists.length == 1 ? 'artist' : 'artists'}',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 18),
            for (final artist in discovered)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RankedArtistRow(
                  artist: artist,
                  accent: accent,
                  fg: fg,
                ),
              ),
          ],
        );

      case _SlideKind.topArtists:
        final artists = summary.topArtists.take(5).toList();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Eyebrow('TOP ARTISTS', accent),
            const SizedBox(height: 6),
            Text(
              'Your favorite voices',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < artists.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RankedArtistRow(
                  rank: i + 1,
                  artist: artists[i],
                  accent: accent,
                  fg: fg,
                ),
              ),
          ],
        );

      case _SlideKind.topArtistSpotlight:
        final top = summary.topArtists.first;
        final share = summary.topArtistSharePercent.round();
        return _SpotlightLayout(
          eyebrow: '#1 ARTIST',
          title: top.name,
          subtitle:
              '${_formatDurationLong(top.totalDuration)} · ${top.playCount} plays',
          caption: share > 0
              ? 'Represented $share% of your listening time'
              : 'Your most-listened artist of the period',
          coverPath: top.coverArtPath,
          accent: accent,
          fg: fg,
          circleCover: true,
        );

      case _SlideKind.loyalArtist:
        final loyal = rewind.yearDetails!.loyalArtist!;
        final days = rewind.yearDetails!.loyalArtistDays;
        return _SpotlightLayout(
          eyebrow: 'CONSTANT COMPANION',
          title: loyal.name,
          subtitle: 'Played on $days different days this year',
          caption: '${loyal.playCount} total plays across the calendar',
          coverPath: loyal.coverArtPath,
          accent: accent,
          fg: fg,
          circleCover: true,
        );

      case _SlideKind.topSongs:
        final songs = summary.topSongs.take(5).toList();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Eyebrow('TOP TRACKS', accent),
            const SizedBox(height: 6),
            Text(
              'On repeat',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < songs.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${i + 1}',
                        style: textTheme.titleMedium?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _RewindArtwork(
                      path: songs[i].song.coverArtPath,
                      size: 46,
                      borderRadius: 8,
                      fallbackColor: fg.withValues(alpha: 0.12),
                      iconColor: fg.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            songs[i].song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyLarge?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${songs[i].song.trackArtistId.value} · ${songs[i].playCount} plays',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: fg.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );

      case _SlideKind.topSongSpotlight:
        final top = summary.topSongs.first;
        return _SpotlightLayout(
          eyebrow: '#1 TRACK',
          title: top.song.title,
          subtitle: top.song.trackArtistId.value,
          caption:
              '${top.playCount} plays · ${_formatDurationLong(top.totalDuration)}',
          coverPath: top.song.coverArtPath,
          accent: accent,
          fg: fg,
        );

      case _SlideKind.replay:
        final replay = rewind.replay!;
        return _SpotlightLayout(
          eyebrow: 'SINGLE-DAY OBSESSION',
          title: replay.song.title,
          subtitle: replay.song.trackArtistId.value,
          caption: 'Played ${replay.plays} times on ${_shortDate(replay.day)}',
          coverPath: replay.song.coverArtPath,
          accent: accent,
          fg: fg,
        );

      case _SlideKind.topAlbum:
        final album = summary.topAlbums.first;
        return _SpotlightLayout(
          eyebrow: 'TOP ALBUM',
          title: album.albumName,
          subtitle: album.artistName,
          caption:
              '${album.playCount} plays · ${_formatDurationLong(album.totalDuration)}',
          coverPath: album.coverArtPath,
          accent: accent,
          fg: fg,
        );

      case _SlideKind.rhythm:
        final favWeekday = summary.favoriteWeekday!;
        final peak = summary.peakDay;
        final maxWeekdayMs = summary.weekdayTotals.values
            .map((d) => d.inMilliseconds)
            .fold<int>(0, math.max);

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Eyebrow('LISTENING RHYTHM', accent),
            const SizedBox(height: 6),
            Text(
              '${_weekdayName(favWeekday)}s hit different',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          height: 92,
                          alignment: Alignment.bottomCenter,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FractionallySizedBox(
                            heightFactor: maxWeekdayMs <= 0
                                ? 0.08
                                : ((summary.weekdayTotals[day] ?? Duration.zero)
                                            .inMilliseconds /
                                        maxWeekdayMs)
                                    .clamp(0.08, 1.0),
                            widthFactor: 1.0,
                            child: Container(
                              decoration: BoxDecoration(
                                color: day == favWeekday
                                    ? accent
                                    : fg.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _shortWeekday(day),
                          style: textTheme.labelSmall?.copyWith(
                            color: day == favWeekday
                                ? accent
                                : fg.withValues(alpha: 0.72),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (peak != null)
              Text(
                'Peak day: ${_shortDate(peak.date)} (${_formatDurationLong(peak.totalDuration)})',
                style: textTheme.bodyMedium?.copyWith(
                  color: fg.withValues(alpha: 0.84),
                ),
              ),
            const SizedBox(height: 4),
            Text(
              'Top 5 tracks concentration: ${summary.topFiveSongsSharePercent.round()}%',
              style: textTheme.bodyMedium?.copyWith(
                color: fg.withValues(alpha: 0.74),
              ),
            ),
          ],
        );

      case _SlideKind.closing:
        final topArtist = summary.topArtists.firstOrNull;
        final topSong = summary.topSongs.firstOrNull;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Eyebrow('REWIND SUMMARY', accent),
            const SizedBox(height: 8),
            Text(
              _formatDurationLong(summary.totalDuration),
              style: textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: fg,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${summary.totalPlays} plays · ${summary.uniqueArtistsCount} artists · ${summary.uniqueSongsCount} tracks',
              style: textTheme.bodyLarge?.copyWith(
                color: fg.withValues(alpha: 0.82),
              ),
            ),
            const SizedBox(height: 20),
            SoftCard(
              color: fg.withValues(alpha: 0.08),
              borderRadius: NexoTokens.radiusMedium,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (topArtist != null)
                    Text(
                      '#1 Artist: ${topArtist.name}',
                      style: textTheme.titleSmall?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (topSong != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '#1 Track: ${topSong.song.title} (${topSong.playCount} plays)',
                      style: textTheme.bodyMedium?.copyWith(
                        color: fg.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    'Longest streak: ${summary.longestStreakDays} ${summary.longestStreakDays == 1 ? 'day' : 'days'}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: fg.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
            ),
            if (data.topTracksForActions.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: onPlayTopTracks,
                      icon: const Icon(PhosphorIconsRegular.play),
                      label: const Text('Play Top Tracks'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    onPressed: isSavingPlaylist ? null : onSavePlaylist,
                    icon: const Icon(PhosphorIconsRegular.listPlus),
                    label: Text(isSavingPlaylist ? 'Saving...' : 'Save'),
                  ),
                ],
              ),
            ],
          ],
        );
    }
  }
}

class _SpotlightLayout extends StatelessWidget {
  const _SpotlightLayout({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.caption,
    required this.coverPath,
    required this.accent,
    required this.fg,
    this.circleCover = false,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final String caption;
  final String? coverPath;
  final Color accent;
  final Color fg;
  final bool circleCover;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Eyebrow(eyebrow, accent),
        const SizedBox(height: 20),
        Center(
          child: _RewindArtwork(
            path: coverPath,
            size: 184,
            borderRadius: circleCover ? 92 : 20,
            fallbackColor: fg.withValues(alpha: 0.12),
            iconColor: accent,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          title,
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            color: fg,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: textTheme.titleMedium?.copyWith(
            color: fg.withValues(alpha: 0.88),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          caption,
          style: textTheme.bodyMedium?.copyWith(
            color: accent,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _RankedArtistRow extends StatelessWidget {
  const _RankedArtistRow({
    this.rank,
    required this.artist,
    required this.accent,
    required this.fg,
  });

  final int? rank;
  final ArtistListeningStat artist;
  final Color accent;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        if (rank != null) ...[
          SizedBox(
            width: 24,
            child: Text(
              '$rank',
              style: textTheme.titleMedium?.copyWith(
                color: accent,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        _RewindArtwork(
          path: artist.coverArtPath,
          size: 46,
          borderRadius: 23,
          fallbackColor: fg.withValues(alpha: 0.12),
          iconColor: accent,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyLarge?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${artist.playCount} plays · ${_formatDurationShort(artist.totalDuration)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: fg.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.accent,
    required this.fg,
  });

  final String label;
  final Color accent;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
    );
  }
}

class _RewindArtwork extends StatelessWidget {
  const _RewindArtwork({
    required this.path,
    required this.size,
    required this.borderRadius,
    required this.fallbackColor,
    required this.iconColor,
  });

  final String? path;
  final double size;
  final double borderRadius;
  final Color fallbackColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final cacheSize = (size * MediaQuery.devicePixelRatioOf(context)).round();

    Widget fallback() {
      return Container(
        width: size,
        height: size,
        color: fallbackColor,
        child: Icon(
          PhosphorIconsRegular.musicNotes,
          size: size * 0.42,
          color: iconColor,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: path != null
          ? Image.file(
              File(path!),
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: cacheSize,
              errorBuilder: (_, __, ___) => fallback(),
            )
          : fallback(),
    );
  }
}

String _periodName(ListeningRewindPeriod period) {
  switch (period) {
    case ListeningRewindPeriod.weeks:
      return '4 Weeks';
    case ListeningRewindPeriod.quarter:
      return '3 Months';
    case ListeningRewindPeriod.halfYear:
      return '6 Months';
    case ListeningRewindPeriod.year:
      return '${DateTime.now().year}';
  }
}

String _periodBadge(ListeningRewindPeriod period) {
  switch (period) {
    case ListeningRewindPeriod.weeks:
      return '4W';
    case ListeningRewindPeriod.quarter:
      return '3M';
    case ListeningRewindPeriod.halfYear:
      return '6M';
    case ListeningRewindPeriod.year:
      return '${DateTime.now().year}';
  }
}

const _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _fullMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _shortWeekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _shortMonth(int month) => _shortMonths[(month - 1).clamp(0, 11)];

String _fullMonth(int month) => _fullMonths[(month - 1).clamp(0, 11)];

String _shortDate(DateTime date) => '${_shortMonth(date.month)} ${date.day}';

String _weekdayName(int weekday) => _weekdays[(weekday - 1).clamp(0, 6)];

String _shortWeekday(int weekday) => _shortWeekdays[(weekday - 1).clamp(0, 6)];

String _formatDurationLong(Duration duration) {
  final totalSeconds = duration.inSeconds;
  if (totalSeconds < 60) {
    return '${totalSeconds}s';
  }
  final totalMinutes = (duration.inMilliseconds / 60000).round();
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) {
    return '$minutes min';
  }
  return '${hours}h ${minutes}m';
}

String _formatDurationShort(Duration duration) {
  final totalSeconds = duration.inSeconds;
  if (totalSeconds < 60) {
    return '${totalSeconds}s';
  }
  final totalMinutes = (duration.inMilliseconds / 60000).round();
  if (totalMinutes < 60) {
    return '${totalMinutes}m';
  }
  final hours = totalMinutes ~/ 60;
  final mins = totalMinutes % 60;
  return mins == 0 ? '${hours}h' : '${hours}h ${mins}m';
}

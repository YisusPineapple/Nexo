import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/error/failures.dart';
import '../providers/navigation_providers.dart';
import '../providers/playback_providers.dart';
import '../widgets/mini_player.dart';
import 'for_you_screen.dart';
import 'library/library_hub_screen.dart';
import 'now_playing_screen.dart';
import 'search_screen.dart';

typedef _NavDestination = ({
  String label,
  IconData icon,
  IconData selectedIcon,
});

const _destinations = <_NavDestination>[
  (
    label: 'For You',
    icon: PhosphorIconsRegular.heart,
    selectedIcon: PhosphorIconsFill.heart
  ),
  (
    label: 'Search',
    icon: PhosphorIconsRegular.magnifyingGlass,
    selectedIcon: PhosphorIconsFill.magnifyingGlass
  ),
  (
    label: 'Library',
    icon: PhosphorIconsRegular.books,
    selectedIcon: PhosphorIconsFill.books
  ),
];

const _screens = <Widget>[
  ForYouScreen(),
  SearchScreen(),
  LibraryHubScreen(),
];

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  static const _wideBreakpoint = 600.0;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _playerAnim;
  double _lastDragDeltaY = 0.0;

  @override
  void initState() {
    super.initState();
    _playerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void dispose() {
    _playerAnim.dispose();
    super.dispose();
  }

  void _togglePlayer() {
    if (_playerAnim.isDismissed) {
      unawaited(_playerAnim.forward());
    } else {
      unawaited(_playerAnim.reverse());
    }
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    final dy = details.primaryDelta ?? 0.0;
    final height = MediaQuery.sizeOf(context).height;
    if (height <= 0.0) {
      return;
    }
    _lastDragDeltaY = dy;
    _playerAnim.value += -dy / height;
  }

  void _handleDragEnd(DragEndDetails details) {
    final lastDelta = _lastDragDeltaY;
    _lastDragDeltaY = 0.0;

    if (_playerAnim.isDismissed || _playerAnim.isCompleted) {
      return;
    }

    final velocity = details.primaryVelocity ?? 0.0;
    if (velocity < -180.0) {
      unawaited(_playerAnim.forward());
    } else if (velocity > 180.0) {
      unawaited(_playerAnim.reverse());
    } else if (lastDelta > 0.0 && _playerAnim.value < 0.85) {
      unawaited(_playerAnim.reverse());
    } else if (lastDelta < 0.0 && _playerAnim.value > 0.15) {
      unawaited(_playerAnim.forward());
    } else if (_playerAnim.value > 0.5) {
      unawaited(_playerAnim.forward());
    } else {
      unawaited(_playerAnim.reverse());
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = ref.watch(selectedNavIndexProvider);
    final queueAsync = ref.watch(playbackControllerProvider);
    final hasQueue = queueAsync.valueOrNull?.currentSong != null;

    ref.listen(playbackControllerProvider, (prev, next) {
      final wasPlaying = prev?.valueOrNull?.currentSong != null;
      final isPlaying = next.valueOrNull?.currentSong != null;
      if (wasPlaying && !isPlaying && !_playerAnim.isDismissed) {
        unawaited(_playerAnim.reverse());
      }
    });

    ref.listen<PlaybackFailure?>(playbackErrorProvider, (prev, next) {
      if (next != null && next != prev && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(next.message)),
          );
      }
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= HomeShell._wideBreakpoint;

        final body = Padding(
          padding: EdgeInsets.only(bottom: hasQueue ? 80.0 : 0.0),
          child: IndexedStack(
            index: selectedIndex,
            children: _screens,
          ),
        );

        void onSelect(int i) {
          ref.read(selectedNavIndexProvider.notifier).state = i;
        }

        final miniPlayer = RepaintBoundary(
          child: AnimatedBuilder(
            animation: _playerAnim,
            builder: (context, child) {
              return Opacity(
                opacity: (1.0 - (_playerAnim.value * 2)).clamp(0.0, 1.0),
                child: IgnorePointer(
                  ignoring: _playerAnim.value > 0.5,
                  child: child,
                ),
              );
            },
            child: MiniPlayer(
              onTap: _togglePlayer,
              onVerticalDragUpdate: _handleDragUpdate,
              onVerticalDragEnd: _handleDragEnd,
            ),
          ),
        );

        Widget scaffold;
        if (isWide) {
          scaffold = Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onSelect,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final d in _destinations)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: Stack(
                    children: [
                      body,
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 800),
                            child: miniPlayer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        } else {
          scaffold = Scaffold(
            body: Stack(
              children: [
                body,
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: miniPlayer,
                ),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: onSelect,
              destinations: [
                for (final d in _destinations)
                  NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: d.label,
                  ),
              ],
            ),
          );
        }

        return Stack(
          children: [
            scaffold,
            AnimatedBuilder(
              animation: _playerAnim,
              child: NowPlayingScreen(
                onClose: _togglePlayer,
                onVerticalDragUpdate: _handleDragUpdate,
                onVerticalDragEnd: _handleDragEnd,
              ),
              builder: (context, nowPlayingChild) {
                if (_playerAnim.value == 0.0) {
                  return const SizedBox.shrink();
                }
                return PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, result) {
                    if (!didPop && !_playerAnim.isDismissed) {
                      unawaited(_playerAnim.reverse());
                    }
                  },
                  child: CallbackShortcuts(
                    bindings: <ShortcutActivator, VoidCallback>{
                      const SingleActivator(LogicalKeyboardKey.escape): () {
                        if (!_playerAnim.isDismissed) {
                          unawaited(_playerAnim.reverse());
                        }
                      },
                    },
                    child: Focus(
                      autofocus: true,
                      child: Transform.translate(
                        offset: Offset(
                          0,
                          constraints.maxHeight * (1 - _playerAnim.value),
                        ),
                        child: nowPlayingChild,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../providers/library_providers.dart';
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
  late AnimationController _playerAnim;
  final GlobalKey _indexedStackKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _playerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    if (Platform.isAndroid) {
      Permission.notification.request();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(
          ref
              .read(indexDirectoriesControllerProvider.notifier)
              .scanOnStartupIfNeeded(),
        );
      }
    });
  }

  @override
  void dispose() {
    _playerAnim.dispose();
    super.dispose();
  }

  void _togglePlayer() {
    if (_playerAnim.isDismissed) {
      _playerAnim.forward();
    } else {
      _playerAnim.reverse();
    }
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    final delta = -details.primaryDelta! / MediaQuery.of(context).size.height;
    _playerAnim.value += delta;
  }

  void _handleDragEnd(DragEndDetails details) {
    if (_playerAnim.isDismissed || _playerAnim.isCompleted) {
      return;
    }

    if (details.primaryVelocity! < -300) {
      _playerAnim.forward();
    } else if (details.primaryVelocity! > 300) {
      _playerAnim.reverse();
    } else if (_playerAnim.value > 0.5) {
      _playerAnim.forward();
    } else {
      _playerAnim.reverse();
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
        _playerAnim.reverse();
      }
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= HomeShell._wideBreakpoint;

        final body = Padding(
          padding: EdgeInsets.only(bottom: hasQueue ? 80.0 : 0.0),
          child: IndexedStack(
            key: _indexedStackKey,
            index: selectedIndex,
            children: _screens,
          ),
        );

        void onSelect(int i) =>
            ref.read(selectedNavIndexProvider.notifier).state = i;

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

        return AnimatedBuilder(
          animation: _playerAnim,
          child: scaffold,
          builder: (context, child) {
            return PopScope(
              canPop: _playerAnim.isDismissed,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop && !_playerAnim.isDismissed) {
                  _playerAnim.reverse();
                }
              },
              child: Stack(
                children: [
                  child!,
                  if (_playerAnim.value > 0)
                    Transform.translate(
                      offset: Offset(
                        0,
                        constraints.maxHeight * (1 - _playerAnim.value),
                      ),
                      child: NowPlayingScreen(
                        onClose: _togglePlayer,
                        onVerticalDragUpdate: _handleDragUpdate,
                        onVerticalDragEnd: _handleDragEnd,
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/error/failures.dart';
import '../../providers/library_providers.dart';
import '../settings_screen.dart';
import 'albums_screen.dart';
import 'artists_screen.dart';
import 'folder_management_screen.dart';
import 'folders_screen.dart';
import 'genres_screen.dart';
import 'playlists_screen.dart';
import 'songs_screen.dart';

final libraryTabProvider = StateProvider<int>((ref) => 0);

class LibraryHubScreen extends ConsumerStatefulWidget {
  const LibraryHubScreen({super.key});

  @override
  ConsumerState<LibraryHubScreen> createState() => _LibraryHubScreenState();
}

class _LibraryHubScreenState extends ConsumerState<LibraryHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 6,
      vsync: this,
      initialIndex: ref.read(libraryTabProvider),
    );

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        ref.read(libraryTabProvider.notifier).state = _tabController.index;
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatIndexingError(Object error) {
    final detail = error is Failure ? error.message : error.toString();
    return 'Library scan failed: $detail';
  }

  @override
  Widget build(BuildContext context) {
    final indexState = ref.watch(indexDirectoriesControllerProvider);
    final isIndexing = indexState is AsyncData && indexState.value != null;
    final progress = indexState.valueOrNull;
    final hasError = indexState.hasError;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Library',
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(PhosphorIconsRegular.folderPlus),
            tooltip: 'Manage folders',
            onPressed: isIndexing
                ? null
                : () {
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const FolderManagementScreen()));
                  },
          ),
          IconButton(
            icon: const Icon(PhosphorIconsRegular.gear),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Songs'),
            Tab(text: 'Playlists'),
            Tab(text: 'Albums'),
            Tab(text: 'Artists'),
            Tab(text: 'Folders'),
            Tab(text: 'Genres'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (isIndexing && progress != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: theme.colorScheme.primaryContainer,
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      progress.total == 0
                          ? 'Discovering audio files... ${progress.current} found'
                          : 'Analyzing tags & artwork... ${progress.current} / ${progress.total}',
                      style: TextStyle(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          if (!isIndexing && hasError)
            Material(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.warning,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _formatIndexingError(indexState.error!),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        unawaited(
                          ref
                              .read(indexDirectoriesControllerProvider.notifier)
                              .retry(),
                        );
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.onErrorContainer,
                      ),
                      child: const Text('Retry'),
                    ),
                    IconButton(
                      icon: Icon(
                        PhosphorIconsRegular.x,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      tooltip: 'Dismiss',
                      onPressed: () {
                        ref
                            .read(indexDirectoriesControllerProvider.notifier)
                            .clearError();
                      },
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                SongsScreen(),
                PlaylistsScreen(),
                AlbumsScreen(),
                ArtistsScreen(),
                FoldersScreen(),
                GenresScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

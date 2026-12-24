import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../../core/utils/result_extensions.dart';
import '../../domain/entities/library_aggregates.dart';
import '../../domain/entities/song.dart';
import '../../domain/entities/song_sort_option.dart';
import '../../domain/usecases/library_group_usecases.dart';
import '../../domain/usecases/use_case.dart';
import '../../domain/value_objects/album_id.dart';
import '../../domain/value_objects/artist_id.dart';
import 'library_providers.dart';
import 'repository_providers.dart';

const int kGroupedSongsPageSize = 50;
const int kGroupedSongsMaxCachedPages = 4;
const Object _unset = Object();

final albumSortProvider = StateProvider<SortConfig<AlbumSortOption>>(
    (ref) => const SortConfig(AlbumSortOption.name));
final artistSortProvider = StateProvider<SortConfig<ArtistSortOption>>(
    (ref) => const SortConfig(ArtistSortOption.name));

final _watchAllAlbumsUseCaseProvider = Provider<WatchAllAlbumsUseCase>((ref) {
  return WatchAllAlbumsUseCase(ref.watch(songRepositoryProvider));
});

final _watchAllArtistsUseCaseProvider = Provider<WatchAllArtistsUseCase>((ref) {
  return WatchAllArtistsUseCase(ref.watch(songRepositoryProvider));
});

final _watchAllGenresUseCaseProvider = Provider<WatchAllGenresUseCase>((ref) {
  return WatchAllGenresUseCase(ref.watch(songRepositoryProvider));
});

final _watchAllFoldersUseCaseProvider = Provider<WatchAllFoldersUseCase>((ref) {
  return WatchAllFoldersUseCase(ref.watch(songRepositoryProvider));
});

final _watchSongsByGenreWindowUseCaseProvider =
    Provider<WatchSongsByGenreWindowUseCase>((ref) {
  return WatchSongsByGenreWindowUseCase(ref.watch(songRepositoryProvider));
});

final _watchSongsCountByGenreUseCaseProvider =
    Provider<WatchSongsCountByGenreUseCase>((ref) {
  return WatchSongsCountByGenreUseCase(ref.watch(songRepositoryProvider));
});

final getSongsByGenreUseCaseProvider = Provider<GetSongsByGenreUseCase>((ref) {
  return GetSongsByGenreUseCase(ref.watch(songRepositoryProvider));
});

final _watchSongsByMultiArtistWindowUseCaseProvider =
    Provider<WatchSongsByMultiArtistWindowUseCase>((ref) {
  return WatchSongsByMultiArtistWindowUseCase(
    ref.watch(songRepositoryProvider),
  );
});

final _watchSongsCountByMultiArtistUseCaseProvider =
    Provider<WatchSongsCountByMultiArtistUseCase>((ref) {
  return WatchSongsCountByMultiArtistUseCase(
    ref.watch(songRepositoryProvider),
  );
});

final getSongsByMultiArtistUseCaseProvider =
    Provider<GetSongsByMultiArtistUseCase>((ref) {
  return GetSongsByMultiArtistUseCase(ref.watch(songRepositoryProvider));
});

final albumsProvider = StreamProvider<List<Album>>((ref) {
  final sortConfig = ref.watch(albumSortProvider);

  return ref.watch(_watchAllAlbumsUseCaseProvider).call((
    sortOption: sortConfig.option,
    isAscending: sortConfig.isAscending,
  )).map((result) => result.unwrapOrThrow());
});

final artistsProvider = StreamProvider<List<Artist>>((ref) {
  final sortConfig = ref.watch(artistSortProvider);

  return ref.watch(_watchAllArtistsUseCaseProvider).call((
    sortOption: sortConfig.option,
    isAscending: sortConfig.isAscending,
  )).map((result) => result.unwrapOrThrow());
});

final genresProvider = StreamProvider<List<Genre>>((ref) {
  return ref
      .watch(_watchAllGenresUseCaseProvider)
      .call(const NoParams())
      .map((result) => result.unwrapOrThrow());
});

final foldersProvider = StreamProvider<List<FolderSummary>>((ref) {
  return ref
      .watch(_watchAllFoldersUseCaseProvider)
      .call(const NoParams())
      .map((result) => result.unwrapOrThrow());
});

class GroupedSongsWindowState {
  const GroupedSongsWindowState({
    required this.totalCount,
    required this.pages,
    required this.loadingPages,
    required this.isInitialLoading,
    this.initialError,
  });

  final int totalCount;
  final Map<int, List<Song>> pages;
  final Set<int> loadingPages;
  final bool isInitialLoading;
  final Failure? initialError;

  Song? songAt(int index) {
    if (index < 0 || index >= totalCount) {
      return null;
    }
    final page = pages[index ~/ kGroupedSongsPageSize];
    if (page == null) {
      return null;
    }
    final offsetInPage = index % kGroupedSongsPageSize;
    if (offsetInPage >= page.length) {
      return null;
    }
    return page[offsetInPage];
  }

  GroupedSongsWindowState copyWith({
    int? totalCount,
    Map<int, List<Song>>? pages,
    Set<int>? loadingPages,
    bool? isInitialLoading,
    Object? initialError = _unset,
  }) {
    return GroupedSongsWindowState(
      totalCount: totalCount ?? this.totalCount,
      pages: pages ?? this.pages,
      loadingPages: loadingPages ?? this.loadingPages,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      initialError: identical(initialError, _unset)
          ? this.initialError
          : initialError as Failure?,
    );
  }
}

class _SongsWindowPaginator {
  _SongsWindowPaginator({
    required Stream<Result<int, Failure>> Function() watchCount,
    required Stream<Result<List<Song>, Failure>> Function(int offset, int limit)
        watchPage,
    required GroupedSongsWindowState Function() getState,
    required void Function(GroupedSongsWindowState) setState,
  })  : _watchCount = watchCount,
        _watchPage = watchPage,
        _getState = getState,
        _setState = setState;

  final Stream<Result<int, Failure>> Function() _watchCount;
  final Stream<Result<List<Song>, Failure>> Function(int offset, int limit)
      _watchPage;
  final GroupedSongsWindowState Function() _getState;
  final void Function(GroupedSongsWindowState) _setState;

  StreamSubscription<Result<int, Failure>>? _countSub;
  final Map<int, StreamSubscription<Result<List<Song>, Failure>>> _pageSubs =
      {};
  final List<int> _lruOrder = [];
  bool _isDisposed = false;

  void init() {
    if (_isDisposed) {
      return;
    }
    _countSub = _watchCount().listen((result) {
      if (_isDisposed) {
        return;
      }
      final current = _getState();
      result.when(
        ok: (count) {
          _setState(current.copyWith(
            totalCount: count,
            isInitialLoading: false,
            initialError: null,
          ));
          _evictPagesBeyondTotal(count);
        },
        err: (failure) {
          _setState(current.copyWith(
            isInitialLoading: false,
            initialError: failure,
          ));
        },
      );
    });

    loadPage(0);
  }

  void loadPage(int pageIndex) {
    if (_isDisposed || pageIndex < 0) {
      return;
    }
    if (_pageSubs.containsKey(pageIndex)) {
      _touchLru(pageIndex);
      return;
    }

    final current = _getState();
    _setState(current.copyWith(
      loadingPages: {...current.loadingPages, pageIndex},
    ));

    final offset = pageIndex * kGroupedSongsPageSize;
    final sub = _watchPage(offset, kGroupedSongsPageSize).listen((result) {
      if (_isDisposed) {
        return;
      }
      result.when(
        ok: (songs) {
          _onPageLoaded(pageIndex, songs);
        },
        err: (_) {
          final state = _getState();
          _setState(state.copyWith(
            loadingPages: {...state.loadingPages}..remove(pageIndex),
          ));
        },
      );
    });

    _pageSubs[pageIndex] = sub;
    _touchLru(pageIndex);
    _evictIfNeeded();
  }

  void retry() {
    if (_isDisposed) {
      return;
    }
    _cancelSubscriptions();
    _setState(_getState().copyWith(
      totalCount: 0,
      pages: const {},
      loadingPages: const {},
      isInitialLoading: true,
      initialError: null,
    ));
    Future.microtask(init);
  }

  void _onPageLoaded(int pageIndex, List<Song> songs) {
    final current = _getState();
    final newPages = Map<int, List<Song>>.of(current.pages)
      ..[pageIndex] = songs;
    final newLoading = {...current.loadingPages}..remove(pageIndex);
    _setState(current.copyWith(pages: newPages, loadingPages: newLoading));
    _touchLru(pageIndex);
  }

  void _touchLru(int pageIndex) {
    _lruOrder.remove(pageIndex);
    _lruOrder.add(pageIndex);
  }

  void _evictIfNeeded() {
    while (_lruOrder.length > kGroupedSongsMaxCachedPages) {
      final toEvict = _lruOrder.removeAt(0);
      _pageSubs.remove(toEvict)?.cancel();

      final current = _getState();
      final newPages = Map<int, List<Song>>.of(current.pages)..remove(toEvict);
      _setState(current.copyWith(pages: newPages));
    }
  }

  void _evictPagesBeyondTotal(int newTotal) {
    final maxPageIndex =
        newTotal == 0 ? -1 : (newTotal - 1) ~/ kGroupedSongsPageSize;

    final toEvict = _lruOrder.where((p) => p > maxPageIndex).toList();
    if (toEvict.isEmpty) {
      return;
    }

    for (final p in toEvict) {
      _lruOrder.remove(p);
      _pageSubs.remove(p)?.cancel();
    }

    final current = _getState();
    final newPages = <int, List<Song>>{};
    for (final entry in current.pages.entries) {
      if (entry.key <= maxPageIndex) {
        newPages[entry.key] = entry.value;
      }
    }
    _setState(current.copyWith(pages: newPages));
  }

  void _cancelSubscriptions() {
    _countSub?.cancel();
    _countSub = null;
    for (final sub in _pageSubs.values) {
      sub.cancel();
    }
    _pageSubs.clear();
    _lruOrder.clear();
  }

  void dispose() {
    _isDisposed = true;
    _cancelSubscriptions();
  }
}

typedef MultiArtistSongsQuery = ({
  String artistName,
  MultiArtistRole role,
});

class MultiArtistSongsNotifier extends AutoDisposeFamilyNotifier<
    GroupedSongsWindowState, MultiArtistSongsQuery> {
  _SongsWindowPaginator? _paginator;

  @override
  GroupedSongsWindowState build(MultiArtistSongsQuery arg) {
    _paginator?.dispose();

    final countUseCase =
        ref.watch(_watchSongsCountByMultiArtistUseCaseProvider);
    final windowUseCase =
        ref.watch(_watchSongsByMultiArtistWindowUseCaseProvider);

    final paginator = _SongsWindowPaginator(
      watchCount: () => countUseCase((
        artistName: arg.artistName,
        role: arg.role,
      )),
      watchPage: (offset, limit) => windowUseCase((
        artistName: arg.artistName,
        role: arg.role,
        offset: offset,
        limit: limit,
        sortOption: SongSortOption.title,
        isAscending: true,
      )),
      getState: () => state,
      setState: (next) => state = next,
    );
    _paginator = paginator;
    ref.onDispose(paginator.dispose);

    Future.microtask(paginator.init);

    return const GroupedSongsWindowState(
      totalCount: 0,
      pages: {},
      loadingPages: {},
      isInitialLoading: true,
    );
  }

  void loadPage(int pageIndex) => _paginator?.loadPage(pageIndex);

  void retryInitialLoad() => _paginator?.retry();
}

final multiArtistSongsProvider = NotifierProvider.autoDispose.family<
    MultiArtistSongsNotifier, GroupedSongsWindowState, MultiArtistSongsQuery>(
  MultiArtistSongsNotifier.new,
);

class GenreSongsNotifier
    extends AutoDisposeFamilyNotifier<GroupedSongsWindowState, String> {
  _SongsWindowPaginator? _paginator;

  @override
  GroupedSongsWindowState build(String arg) {
    _paginator?.dispose();

    final countUseCase = ref.watch(_watchSongsCountByGenreUseCaseProvider);
    final windowUseCase = ref.watch(_watchSongsByGenreWindowUseCaseProvider);

    final paginator = _SongsWindowPaginator(
      watchCount: () => countUseCase(arg),
      watchPage: (offset, limit) => windowUseCase((
        genre: arg,
        offset: offset,
        limit: limit,
        sortOption: SongSortOption.title,
        isAscending: true,
      )),
      getState: () => state,
      setState: (next) => state = next,
    );
    _paginator = paginator;
    ref.onDispose(paginator.dispose);

    Future.microtask(paginator.init);

    return const GroupedSongsWindowState(
      totalCount: 0,
      pages: {},
      loadingPages: {},
      isInitialLoading: true,
    );
  }

  void loadPage(int pageIndex) => _paginator?.loadPage(pageIndex);

  void retryInitialLoad() => _paginator?.retry();
}

final genreSongsProvider = NotifierProvider.autoDispose
    .family<GenreSongsNotifier, GroupedSongsWindowState, String>(
  GenreSongsNotifier.new,
);

final albumSongsProvider =
    StreamProvider.autoDispose.family<List<Song>, String>((ref, albumId) {
  final repo = ref.watch(songRepositoryProvider);
  return repo
      .watchSongsByAlbum(AlbumId(albumId))
      .map((result) => result.unwrapOrThrow());
});

final artistSongsProvider =
    StreamProvider.autoDispose.family<List<Song>, String>((ref, artistId) {
  final repo = ref.watch(songRepositoryProvider);
  return repo
      .watchSongsByArtist(ArtistId(artistId))
      .map((result) => result.unwrapOrThrow());
});

final folderSongsProvider =
    StreamProvider.autoDispose.family<List<Song>, String>((ref, folderPath) {
  final repo = ref.watch(songRepositoryProvider);
  return repo
      .watchSongsByFolder(folderPath)
      .map((result) => result.unwrapOrThrow());
});

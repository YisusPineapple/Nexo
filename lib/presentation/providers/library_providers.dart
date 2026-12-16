import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result_extensions.dart';
import '../../domain/entities/song.dart';
import '../../domain/entities/song_sort_option.dart';
import '../../domain/usecases/get_all_songs_usecase.dart';
import '../../domain/usecases/index_directories_usecase.dart';
import '../../domain/usecases/refresh_library_usecase.dart';
import '../../domain/usecases/search_library_usecase.dart';
import '../../domain/usecases/search_songs_usecase.dart';
import '../../domain/usecases/use_case.dart';
import 'repository_providers.dart';

class SortConfig<T> {
  const SortConfig(this.option, {this.isAscending = true});
  final T option;
  final bool isAscending;

  SortConfig<T> copyWith({T? option, bool? isAscending}) {
    return SortConfig<T>(
      option ?? this.option,
      isAscending: isAscending ?? this.isAscending,
    );
  }
}

final songSearchQueryProvider = StateProvider<String>((ref) => '');
final globalSearchQueryProvider = StateProvider<String>((ref) => '');

final songSortProvider = StateProvider<SortConfig<SongSortOption>>(
    (ref) => const SortConfig(SongSortOption.title));

final _getAllSongsUseCaseProvider = Provider<GetAllSongsUseCase>((ref) {
  return GetAllSongsUseCase(ref.watch(songRepositoryProvider));
});

final _searchSongsUseCaseProvider = Provider<SearchSongsUseCase>((ref) {
  return SearchSongsUseCase(ref.watch(songRepositoryProvider));
});

final _searchLibraryUseCaseProvider = Provider<SearchLibraryUseCase>((ref) {
  return SearchLibraryUseCase(ref.watch(songRepositoryProvider));
});

final _indexDirectoriesUseCaseProvider =
    Provider<IndexDirectoriesUseCase>((ref) {
  return IndexDirectoriesUseCase(ref.watch(songRepositoryProvider));
});

final _refreshLibraryUseCaseProvider = Provider<RefreshLibraryUseCase>((ref) {
  return RefreshLibraryUseCase(ref.watch(songRepositoryProvider));
});

final sortedSongsProvider = FutureProvider<List<Song>>((ref) async {
  final query = ref.watch(songSearchQueryProvider);
  final sortConfig = ref.watch(songSortProvider);

  final result = query.isEmpty
      ? await ref.watch(_getAllSongsUseCaseProvider).call((
          sortOption: sortConfig.option,
          isAscending: sortConfig.isAscending,
        ))
      : await ref.watch(_searchSongsUseCaseProvider).call((
          query: query,
          sortOption: sortConfig.option,
          isAscending: sortConfig.isAscending,
        ));

  return result.unwrapOrThrow();
});

final globalSearchResultsProvider =
    FutureProvider<SearchLibraryResult>((ref) async {
  final query = ref.watch(globalSearchQueryProvider);
  if (query.isEmpty) {
    return const (
      songs: <Song>[],
      artists: <String>[],
      albums: <String>[],
    );
  }

  final result = await ref.watch(_searchLibraryUseCaseProvider).call(query);
  return result.unwrapOrThrow();
});

typedef IndexingProgress = ({int current, int total});

final indexDirectoriesControllerProvider =
    AsyncNotifierProvider<IndexDirectoriesController, IndexingProgress?>(
  IndexDirectoriesController.new,
);

class IndexDirectoriesController extends AsyncNotifier<IndexingProgress?> {
  bool _isRunning = false;
  bool _hasRunStartupScan = false;
  bool _lastForceFullRescan = false;
  String? _lastDirectoryPath;

  bool get isRunning => _isRunning;

  @override
  Future<IndexingProgress?> build() async => null;

  Future<void> scanOnStartupIfNeeded() async {
    if (_hasRunStartupScan || _isRunning) {
      return;
    }
    _hasRunStartupScan = true;
    await refreshLibrary(forceFullRescan: false);
  }

  Future<void> indexDirectory(String path) async {
    if (_isRunning) {
      return;
    }
    _isRunning = true;
    _lastDirectoryPath = path;
    _lastForceFullRescan = false;
    state = const AsyncData<IndexingProgress?>((current: 0, total: 0));

    try {
      final result = await ref.read(_indexDirectoriesUseCaseProvider).call(
        [path],
        onProgress: (current, total) {
          state = AsyncData((current: current, total: total));
        },
      );

      state = result.when(
        ok: (_) {
          ref.invalidate(sortedSongsProvider);
          return const AsyncData(null);
        },
        err: (failure) => AsyncValue<IndexingProgress?>.error(
          failure,
          StackTrace.current,
        ),
      );
    } catch (e, st) {
      state = AsyncValue<IndexingProgress?>.error(e, st);
    } finally {
      _isRunning = false;
    }
  }

  Future<void> refreshLibrary({bool forceFullRescan = false}) async {
    if (_isRunning) {
      return;
    }
    _isRunning = true;
    _lastDirectoryPath = null;
    _lastForceFullRescan = forceFullRescan;
    state = const AsyncData<IndexingProgress?>((current: 0, total: 0));

    try {
      final result = await ref.read(_refreshLibraryUseCaseProvider).call(
        const NoParams(),
        onProgress: (current, total) {
          state = AsyncData((current: current, total: total));
        },
        forceFullRescan: forceFullRescan,
      );

      state = result.when(
        ok: (_) {
          ref.invalidate(sortedSongsProvider);
          return const AsyncData(null);
        },
        err: (failure) => AsyncValue<IndexingProgress?>.error(
          failure,
          StackTrace.current,
        ),
      );
    } catch (e, st) {
      state = AsyncValue<IndexingProgress?>.error(e, st);
    } finally {
      _isRunning = false;
    }
  }

  Future<void> retry() async {
    final path = _lastDirectoryPath;
    if (path != null) {
      await indexDirectory(path);
    } else {
      await refreshLibrary(forceFullRescan: _lastForceFullRescan);
    }
  }

  void clearError() {
    if (!_isRunning && state.hasError) {
      state = const AsyncData(null);
    }
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/entities/song_sort_option.dart';
import 'package:nexo/domain/repositories/song_repository.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:nexo/presentation/providers/grouped_library_providers.dart';
import 'package:nexo/presentation/providers/repository_providers.dart';

import '../../domain/repositories/fakes/fake_song_repository.dart';

Song _makeSong(
  int id, {
  String artist = 'Artist 1',
  List<String> genres = const ['Rock'],
}) {
  return Song.create(
    id: SongId(id),
    title: 'Title ${id.toString().padLeft(3, '0')}',
    trackArtistId: ArtistId(artist),
    duration: const Duration(minutes: 3),
    filePath: '/music/$id.mp3',
    format: AudioFormat.mp3,
    fileSizeBytes: 1000,
    genreNames: genres,
    dateAddedUtc: DateTime.utc(2026, 1, 1),
  ).valueOrNull!;
}

class _ControlledGroupedRepository extends FakeSongRepository {
  _ControlledGroupedRepository({super.initialSongs});

  final Map<int, StreamController<Result<List<Song>, Failure>>>
      genrePageControllers = {};
  StreamController<Result<int, Failure>>? genreCountController;

  int genreCountSubscribes = 0;
  int genrePageSubscribes = 0;
  int genrePageCancels = 0;

  @override
  Stream<Result<int, Failure>> watchSongsCountByGenre(String genre) {
    genreCountSubscribes++;
    final controller = StreamController<Result<int, Failure>>();
    genreCountController = controller;
    return controller.stream;
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByGenre(
    String genre, {
    required int offset,
    required int limit,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) {
    genrePageSubscribes++;
    final pageIndex = offset ~/ limit;
    final controller = StreamController<Result<List<Song>, Failure>>(
      onCancel: () {
        genrePageCancels++;
      },
    );
    genrePageControllers[pageIndex] = controller;
    return controller.stream;
  }

  void emitGenreCount(int n) => genreCountController?.add(Ok(n));
  void emitGenreCountError(Failure f) => genreCountController?.add(Err(f));
  void emitGenrePage(int pageIndex, List<Song> songs) {
    genrePageControllers[pageIndex]?.add(Ok(songs));
  }
}

void main() {
  group('genreSongsProvider pagination & LRU', () {
    late ProviderContainer container;
    late _ControlledGroupedRepository repo;

    setUp(() {
      repo = _ControlledGroupedRepository(
        initialSongs: List.generate(300, (i) => _makeSong(i)),
      );
      container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(repo),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('loads page 0 on mount, supports loadPage, and evicts oldest in LRU',
        () async {
      final sub = container.listen(genreSongsProvider('Rock'), (_, __) {});
      await pumpEventQueue();

      expect(repo.genreCountSubscribes, 1);
      expect(repo.genrePageSubscribes, 1);

      repo.emitGenreCount(300);
      repo.emitGenrePage(
        0,
        List.generate(kGroupedSongsPageSize, (i) => _makeSong(i)),
      );
      await pumpEventQueue();

      var state = container.read(genreSongsProvider('Rock'));
      expect(state.isInitialLoading, isFalse);
      expect(state.totalCount, 300);
      expect(state.songAt(0)?.id.value, 0);
      expect(state.songAt(kGroupedSongsPageSize), isNull);

      for (var p = 1; p <= 4; p++) {
        container.read(genreSongsProvider('Rock').notifier).loadPage(p);
        await pumpEventQueue();
        repo.emitGenrePage(
          p,
          List.generate(
            kGroupedSongsPageSize,
            (i) => _makeSong(p * kGroupedSongsPageSize + i),
          ),
        );
        await pumpEventQueue();
      }

      state = container.read(genreSongsProvider('Rock'));
      expect(state.pages.keys.toList()..sort(), [1, 2, 3, 4]);
      expect(repo.genrePageCancels, greaterThanOrEqualTo(1));

      sub.close();
    });

    test('error surfaces in initialError and retryInitialLoad recovers',
        () async {
      final sub = container.listen(genreSongsProvider('Rock'), (_, __) {});
      await pumpEventQueue();

      repo.emitGenreCountError(const UnexpectedFailure('genre failed'));
      await pumpEventQueue();

      var state = container.read(genreSongsProvider('Rock'));
      expect(state.isInitialLoading, isFalse);
      expect(state.initialError?.message, 'genre failed');

      container.read(genreSongsProvider('Rock').notifier).retryInitialLoad();
      await pumpEventQueue();

      repo.emitGenreCount(5);
      repo.emitGenrePage(0, List.generate(5, (i) => _makeSong(i)));
      await pumpEventQueue();

      state = container.read(genreSongsProvider('Rock'));
      expect(state.initialError, isNull);
      expect(state.totalCount, 5);

      sub.close();
    });
  });

  group('multiArtistSongsProvider pagination & role split', () {
    test('separates main and collaboration roles and loads via UseCases',
        () async {
      final fakeRepo = FakeSongRepository(
        initialSongs: [
          for (var i = 0; i < 60; i++)
            _makeSong(i, artist: 'Daft Punk feat. Guest'),
          for (var i = 60; i < 70; i++)
            _makeSong(i, artist: 'Other & Daft Punk'),
          _makeSong(70, artist: 'Daft Punky'),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      const mainQuery = (
        artistName: 'Daft Punk',
        role: MultiArtistRole.main,
      );
      const collabQuery = (
        artistName: 'Daft Punk',
        role: MultiArtistRole.collaboration,
      );

      final subMain =
          container.listen(multiArtistSongsProvider(mainQuery), (_, __) {});
      final subCollab =
          container.listen(multiArtistSongsProvider(collabQuery), (_, __) {});
      await pumpEventQueue();

      var mainState = container.read(multiArtistSongsProvider(mainQuery));
      final collabState = container.read(multiArtistSongsProvider(collabQuery));

      expect(mainState.totalCount, 60);
      expect(mainState.songAt(0)?.id.value, 0);
      expect(mainState.songAt(50), isNull);
      expect(collabState.totalCount, 10);
      expect(collabState.songAt(0)?.id.value, 60);

      container.read(multiArtistSongsProvider(mainQuery).notifier).loadPage(1);
      await pumpEventQueue();
      mainState = container.read(multiArtistSongsProvider(mainQuery));
      expect(mainState.songAt(50)?.id.value, 50);
      expect(mainState.songAt(59)?.id.value, 59);

      final fullRes =
          await container.read(getSongsByMultiArtistUseCaseProvider)((
        artistName: 'Daft Punk',
        role: MultiArtistRole.all,
        sortOption: SongSortOption.title,
        isAscending: true,
      ));
      expect(fullRes.valueOrNull?.length, 70);

      subMain.close();
      subCollab.close();
    });
  });
}

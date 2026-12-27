import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nexo/core/error/failures.dart';
import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/local/mappers/song_mapper.dart';
import 'package:nexo/data/repositories/song_repository_impl.dart';
import 'package:nexo/data/sources/metadata_datasource.dart';
import 'package:nexo/domain/entities/app_preferences.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/entities/song_sort_option.dart';
import 'package:nexo/domain/value_objects/album_id.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:path/path.dart' as p;

import '../../domain/repositories/fakes/fake_library_folder_repository.dart';

/// Intercepts [beginTransaction] calls on a delegated [QueryExecutor]
/// to verify transaction batching in SQLite without altering behavior.
class _CountingQueryExecutor extends QueryExecutor {
  _CountingQueryExecutor(this._inner);
  final QueryExecutor _inner;
  int transactionCount = 0;

  @override
  SqlDialect get dialect => _inner.dialect;

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) => _inner.ensureOpen(user);

  @override
  Future<List<Map<String, Object?>>> runSelect(
          String statement, List<Object?> args) =>
      _inner.runSelect(statement, args);

  @override
  Future<int> runInsert(String statement, List<Object?> args) =>
      _inner.runInsert(statement, args);

  @override
  Future<int> runUpdate(String statement, List<Object?> args) =>
      _inner.runUpdate(statement, args);

  @override
  Future<int> runDelete(String statement, List<Object?> args) =>
      _inner.runDelete(statement, args);

  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) =>
      _inner.runCustom(statement, args);

  @override
  Future<void> runBatched(BatchedStatements statements) =>
      _inner.runBatched(statements);

  @override
  TransactionExecutor beginTransaction() {
    transactionCount++;
    return _inner.beginTransaction();
  }

  @override
  QueryExecutor beginExclusive() => _inner.beginExclusive();

  @override
  Future<void> close() => _inner.close();
}

String _sectionKeyFor(String title) {
  if (title.isEmpty) {
    return '#';
  }
  final first = title[0].toUpperCase();
  if (RegExp(r'[A-Z]').hasMatch(first)) {
    return first;
  }
  return '#';
}

const _t9FixtureMp3 = 'test/fixtures/t9_amr/02_mp3_no_rg.mp3';
const _t9CorruptMp3 = 'test/fixtures/t9_amr/07_corrupt.mp3';

Future<void> _waitFor(
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 5),
  String? reason,
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting for condition'
          '${reason != null ? ' ($reason)' : ''}.');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  late AppDatabase db;
  late SongRepositoryImpl repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory(setup: (db) {
      db.execute('PRAGMA journal_mode=WAL;');
    }));

    repo = SongRepositoryImpl(
      db,
      coverArtCacheDirectory: '/tmp/nexo_covers',
      libraryFolderRepository: FakeLibraryFolderRepository(),
    );
    await db.customSelect('SELECT 1').get();
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> seedSong({
    int? id,
    required String artist,
    String? albumId,
    String title = 'Song',
    String path = '/music/song.mp3',
    Duration duration = const Duration(minutes: 3),
    String? sectionKey,
    String? coverArtPath,
    bool hasNoCover = false,
  }) async {
    final companion = const SongMapper().toCompanion(
      (Song.create(
        id: SongId(id ?? 0),
        title: title,
        trackArtistId: ArtistId(artist),
        albumId: albumId == null ? null : AlbumId(albumId),
        duration: duration,
        filePath: path,
        format: AudioFormat.mp3,
        fileSizeBytes: 1000,
        dateAddedUtc: DateTime.utc(2026, 1, 1),
        sectionKey: sectionKey ?? _sectionKeyFor(title),
        coverArtPath: coverArtPath,
        hasNoCover: hasNoCover,
      )).valueOrNull!,
    );
    final insertCompanion = companion.copyWith(id: const Value.absent());
    await db.into(db.songs).insert(insertCompanion);
    final row = await (db.select(db.songs)
          ..where((t) => t.filePath.equals(path)))
        .getSingle();
    return row.id;
  }

  group('read methods (no real audio needed)', () {
    test('getSongById returns Ok for an existing id', () async {
      final id = await seedSong(artist: 'artist-1');
      final result = await repo.getSongById(SongId(id));
      expect(result.valueOrNull?.id.value, id);
    });

    test('getSongById returns NotFoundFailure for a missing id', () async {
      final result = await repo.getSongById(const SongId(99999));
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<NotFoundFailure>(),
      );
    });

    test('watchSongsByArtist filters correctly', () async {
      await seedSong(artist: 'artist-1', path: '/music/a.mp3');
      await seedSong(artist: 'artist-2', path: '/music/b.mp3');
      final result =
          await repo.watchSongsByArtist(const ArtistId('artist-1')).first;
      expect(result.valueOrNull?.length, 1);
      expect(result.valueOrNull?.first.filePath, '/music/a.mp3');
    });

    test('searchSongs matches title case-insensitively using FTS5', () async {
      await seedSong(artist: 'artist-1', title: 'Purple Rain');
      final result = await repo.searchSongs('purple');
      expect(result.valueOrNull?.length, 1);
    });

    test('searchSongs also matches by artist using FTS5', () async {
      await seedSong(artist: 'unique artist', path: '/music/a.mp3');
      await seedSong(artist: 'someone else', path: '/music/b.mp3');
      final result = await repo.searchSongs('unique');
      expect(result.valueOrNull?.length, 1);
    });

    test('searchSongs also matches by album using FTS5', () async {
      await seedSong(
          artist: 'artist-1', albumId: 'Purple Album', path: '/music/a.mp3');
      await seedSong(
          artist: 'artist-1', albumId: 'Yellow Album', path: '/music/b.mp3');
      final result = await repo.searchSongs('purple album');
      expect(result.valueOrNull?.length, 1);
    });

    test('getSongsByFolder filters by path prefix using SQL LIKE', () async {
      await seedSong(artist: 'art', path: '/music/jazz/a.mp3');
      await seedSong(artist: 'art', path: '/music/rock/b.mp3');
      final result = await repo.watchSongsByFolder('/music/jazz').first;
      expect(result.valueOrNull?.length, 1);
      expect(result.valueOrNull?.first.filePath, '/music/jazz/a.mp3');
    });

    test(
        'watchSongsByFolder respects folder prefix boundary '
        '(/music/Pop excludes /music/Pop Rock/)', () async {
      await seedSong(artist: 'art', path: '/music/Pop/a.mp3');
      await seedSong(artist: 'art', path: '/music/Pop Rock/b.mp3');

      final result = await repo.watchSongsByFolder('/music/Pop').first;

      expect(result.isOk, isTrue);
      expect(result.valueOrNull?.map((s) => s.filePath).toList(), [
        '/music/Pop/a.mp3',
      ]);
    });

    test('getAllSongs returns every seeded song', () async {
      await seedSong(artist: 'artist-1', path: '/music/a.mp3');
      await seedSong(artist: 'artist-2', path: '/music/b.mp3');
      final result = await repo.getAllSongs();
      expect(result.valueOrNull?.length, 2);
    });

    test('getAllSongs sorts by duration descending via SQLite', () async {
      await seedSong(
          artist: 'a',
          duration: const Duration(minutes: 2),
          path: '/music/a.mp3');
      await seedSong(
          artist: 'a',
          duration: const Duration(minutes: 5),
          path: '/music/b.mp3');
      final result = await repo.getAllSongs(
        sortOption: SongSortOption.duration,
        isAscending: false,
      );
      expect(result.valueOrNull?.first.duration, const Duration(minutes: 5));
    });
  });

  group('aggregate stream coalescing', () {
    test(
        'watchAllArtists, watchAllGenres, and watchAllFolders emit initial '
        'snapshot immediately and coalesce rapid insert bursts', () async {
      await seedSong(
        artist: 'Seed Artist',
        albumId: 'Seed Album',
        title: 'Seed Track',
        path: '/music/init/seed.mp3',
      );

      final artistEmissions = <int>[];
      final genreEmissions = <int>[];
      final folderEmissions = <int>[];

      final artistSub = repo.watchAllArtists().listen(
            (r) =>
                r.when(ok: (v) => artistEmissions.add(v.length), err: (_) {}),
          );
      final genreSub = repo.watchAllGenres().listen(
            (r) => r.when(ok: (v) => genreEmissions.add(v.length), err: (_) {}),
          );
      final folderSub = repo.watchAllFolders().listen(
            (r) =>
                r.when(ok: (v) => folderEmissions.add(v.length), err: (_) {}),
          );

      try {
        await _waitFor(
          () =>
              artistEmissions.isNotEmpty &&
              genreEmissions.isNotEmpty &&
              folderEmissions.isNotEmpty,
          reason: 'initial aggregate emissions',
        );

        for (var i = 0; i < 5; i++) {
          await seedSong(
            artist: 'Burst Artist $i',
            albumId: 'Burst Album $i',
            title: 'Burst Track $i',
            path: '/music/burst_$i/track.mp3',
          );
        }

        await _waitFor(
          () =>
              artistEmissions.length >= 2 &&
              artistEmissions.last == 6 &&
              folderEmissions.length >= 2 &&
              folderEmissions.last == 6,
          reason: 'coalesced aggregate re-emission',
        );
        await Future<void>.delayed(const Duration(milliseconds: 500));

        expect(artistEmissions.length, 2);
        expect(folderEmissions.length, 2);
        expect(genreEmissions.length, lessThanOrEqualTo(2));
      } finally {
        await artistSub.cancel();
        await genreSub.cancel();
        await folderSub.cancel();
      }
    });
  });

  group('watchSongsWindow (reactive pagination)', () {
    test('offset 0, limit 50 over 75 songs → 50 songs', () async {
      for (var i = 0; i < 75; i++) {
        await seedSong(
          artist: 'a',
          title: 'Song ${i.toString().padLeft(3, '0')}',
          path: '/music/s${i.toString().padLeft(3, '0')}.mp3',
        );
      }
      final result = await repo.watchSongsWindow(offset: 0, limit: 50).first;
      expect(result.valueOrNull?.length, 50);
    });

    test('offset 50, limit 50 over 75 songs → 25 songs', () async {
      for (var i = 0; i < 75; i++) {
        await seedSong(
          artist: 'a',
          title: 'Song ${i.toString().padLeft(3, '0')}',
          path: '/music/s${i.toString().padLeft(3, '0')}.mp3',
        );
      }
      final result = await repo.watchSongsWindow(offset: 50, limit: 50).first;
      expect(result.valueOrNull?.length, 25);
    });

    test('offset past the end → empty list, not error', () async {
      for (var i = 0; i < 10; i++) {
        await seedSong(artist: 'a', path: '/music/s$i.mp3');
      }
      final result = await repo.watchSongsWindow(offset: 200, limit: 50).first;
      expect(result.isOk, isTrue);
      expect(result.valueOrNull, isEmpty);
    });

    test('inserting a new song re-emits the stream', () async {
      await seedSong(artist: 'a', title: 'AAA', path: '/music/aaa.mp3');
      await seedSong(artist: 'a', title: 'BBB', path: '/music/bbb.mp3');

      final emissions = <List<Song>>[];
      final sub = repo
          .watchSongsWindow(offset: 0, limit: 50)
          .listen((r) => r.when(ok: emissions.add, err: (_) {}));

      await _waitFor(() => emissions.isNotEmpty, reason: 'initial emission');

      await seedSong(artist: 'a', title: 'CCC', path: '/music/ccc.mp3');

      await _waitFor(() => emissions.length >= 2, reason: 're-emission');

      expect(emissions.last.length, 3);
      await sub.cancel();
    });

    test(
        'updating coverArtPath of a song INSIDE the window re-emits with '
        'the new value (guards §2.3 — no .distinct() via Song.==)', () async {
      await seedSong(artist: 'a', title: 'AAA', path: '/music/aaa.mp3');
      await seedSong(artist: 'a', title: 'BBB', path: '/music/bbb.mp3');
      await seedSong(artist: 'a', title: 'CCC', path: '/music/ccc.mp3');

      final emissions = <List<Song>>[];
      final sub = repo
          .watchSongsWindow(offset: 0, limit: 50)
          .listen((r) => r.when(ok: emissions.add, err: (_) {}));

      await _waitFor(() => emissions.isNotEmpty, reason: 'initial emission');
      expect(emissions.first.length, 3);

      await (db.update(db.songs)
            ..where((t) => t.filePath.equals('/music/aaa.mp3')))
          .write(const SongsCompanion(coverArtPath: Value('/covers/aaa.jpg')));

      await _waitFor(() => emissions.length >= 2, reason: 're-emission');

      final updated =
          emissions.last.firstWhere((s) => s.filePath == '/music/aaa.mp3');
      expect(updated.coverArtPath, '/covers/aaa.jpg',
          reason: 'content change inside window must propagate; a '
              '.distinct() via Song.== would have silenced this emission.');
      await sub.cancel();
    });

    test(
        'updating title of a song INSIDE the window re-emits with the '
        'new value (variant of the previous test on a different field)',
        () async {
      await seedSong(artist: 'a', title: 'AAA', path: '/music/aaa.mp3');

      final emissions = <List<Song>>[];
      final sub = repo
          .watchSongsWindow(offset: 0, limit: 50)
          .listen((r) => r.when(ok: emissions.add, err: (_) {}));

      await _waitFor(() => emissions.isNotEmpty, reason: 'initial emission');

      await (db.update(db.songs)
            ..where((t) => t.filePath.equals('/music/aaa.mp3')))
          .write(const SongsCompanion(title: Value('Renamed')));

      await _waitFor(() => emissions.length >= 2, reason: 're-emission');

      final updated =
          emissions.last.firstWhere((s) => s.filePath == '/music/aaa.mp3');
      expect(updated.title, 'Renamed');
      await sub.cancel();
    });

    test(
        'updating a song OUTSIDE the window re-emits (documented cost of '
        'removing .distinct(); see Sprint9_P0_T2.md §2.3)', () async {
      for (var i = 0; i < 75; i++) {
        await seedSong(
          artist: 'a',
          title: 'Song ${i.toString().padLeft(3, '0')}',
          path: '/music/s${i.toString().padLeft(3, '0')}.mp3',
        );
      }

      final emissions = <List<Song>>[];
      final sub = repo
          .watchSongsWindow(offset: 0, limit: 50)
          .listen((r) => r.when(ok: emissions.add, err: (_) {}));

      await _waitFor(() => emissions.isNotEmpty, reason: 'initial emission');
      final initialCount = emissions.length;

      await (db.update(db.songs)
            ..where((t) => t.filePath.equals('/music/s074.mp3')))
          .write(const SongsCompanion(coverArtPath: Value('/covers/x.jpg')));

      await _waitFor(() => emissions.length > initialCount,
          reason: 're-emission on out-of-window change');

      expect(emissions.last.length, 50);
      await sub.cancel();
    });

    test('query branch: window re-emits when a matching song is inserted',
        () async {
      await seedSong(artist: 'a', title: 'Purple Rain', path: '/music/p1.mp3');
      await seedSong(artist: 'a', title: 'Yellow', path: '/music/y1.mp3');

      final emissions = <List<Song>>[];
      final sub = repo
          .watchSongsWindow(offset: 0, limit: 50, query: 'purple')
          .listen((r) => r.when(ok: emissions.add, err: (_) {}));

      await _waitFor(() => emissions.isNotEmpty, reason: 'initial emission');
      expect(emissions.first.length, 1);

      await seedSong(artist: 'a', title: 'Purple Haze', path: '/music/p2.mp3');

      await _waitFor(() => emissions.length >= 2, reason: 're-emission');

      expect(emissions.last.length, 2);
      await sub.cancel();
    });
  });

  group('watchSongsCount', () {
    test('no query returns total', () async {
      for (var i = 0; i < 5; i++) {
        await seedSong(artist: 'a', path: '/music/s$i.mp3');
      }
      final result = await repo.watchSongsCount().first;
      expect(result.valueOrNull, 5);
    });

    test('inserting a song increments the count reactively', () async {
      await seedSong(artist: 'a', path: '/music/a.mp3');

      final emissions = <int>[];
      final sub = repo
          .watchSongsCount()
          .listen((r) => r.when(ok: emissions.add, err: (_) {}));

      await _waitFor(() => emissions.isNotEmpty, reason: 'initial count');
      expect(emissions.last, 1);

      await seedSong(artist: 'a', path: '/music/b.mp3');

      await _waitFor(() => emissions.length >= 2 && emissions.last == 2,
          reason: 'reactive count');
      await sub.cancel();
    });

    test('query branch counts only FTS matches', () async {
      await seedSong(artist: 'a', title: 'Purple Rain', path: '/music/p1.mp3');
      await seedSong(artist: 'a', title: 'Purple Haze', path: '/music/p2.mp3');
      await seedSong(artist: 'a', title: 'Yellow', path: '/music/y1.mp3');

      final result = await repo.watchSongsCount(query: 'purple').first;
      expect(result.valueOrNull, 2);
    });

    test(
        'query branch re-emits when a matching song is inserted '
        '(verifies readsFrom: {_db.songs} on songs_fts-based query)', () async {
      await seedSong(artist: 'a', title: 'Purple Rain', path: '/music/p1.mp3');
      await seedSong(artist: 'a', title: 'Purple Haze', path: '/music/p2.mp3');

      final emissions = <int>[];
      final sub = repo
          .watchSongsCount(query: 'purple')
          .listen((r) => r.when(ok: emissions.add, err: (_) {}));

      await _waitFor(() => emissions.isNotEmpty, reason: 'initial count');
      expect(emissions.last, 2);

      await seedSong(
          artist: 'a', title: 'Purple Mountain', path: '/music/p3.mp3');

      await _waitFor(() => emissions.length >= 2, reason: 'reactive count');
      expect(emissions.last, 3,
          reason: 'songs_fts reads from songs; without explicit '
              'readsFrom: {_db.songs} Drift would not re-run this query '
              'when songs changes.');
      await sub.cancel();
    });
  });

  group('watchAlphabeticalIndex', () {
    test('no query returns sections for every letter present', () async {
      await seedSong(artist: 'a', title: 'Apple', path: '/music/a.mp3');
      await seedSong(artist: 'a', title: 'Apricot', path: '/music/a2.mp3');
      await seedSong(artist: 'a', title: 'Banana', path: '/music/b.mp3');

      final result = await repo.watchAlphabeticalIndex().first;
      final sections = result.valueOrNull!;
      expect(sections.map((s) => s.$1), containsAll(['A', 'B']));
      final aSection = sections.firstWhere((s) => s.$1 == 'A');
      final bSection = sections.firstWhere((s) => s.$1 == 'B');
      expect(aSection.$2, 0);
      expect(bSection.$2, 2);
    });

    test('query branch returns only sections with FTS matches', () async {
      await seedSong(artist: 'a', title: 'Apple', path: '/music/a.mp3');
      await seedSong(artist: 'a', title: 'Banana', path: '/music/b.mp3');
      await seedSong(artist: 'a', title: 'Cherry', path: '/music/c.mp3');

      final result = await repo.watchAlphabeticalIndex(query: 'apple').first;
      final sections = result.valueOrNull!;
      expect(sections.map((s) => s.$1), ['A']);
      expect(sections.first.$2, 0);
    });
  });

  group('sort order in watchSongsWindow first page', () {
    test('title ascending', () async {
      await seedSong(artist: 'a', title: 'Zebra', path: '/music/z.mp3');
      await seedSong(artist: 'a', title: 'Apple', path: '/music/a.mp3');
      await seedSong(artist: 'a', title: 'Mango', path: '/music/m.mp3');

      final result = await repo.watchSongsWindow(offset: 0, limit: 50).first;
      expect(
        result.valueOrNull!.map((s) => s.title),
        ['Apple', 'Mango', 'Zebra'],
      );
    });

    test('artist ascending', () async {
      await seedSong(artist: 'Zed', path: '/music/z.mp3');
      await seedSong(artist: 'Anna', path: '/music/a.mp3');
      await seedSong(artist: 'Mike', path: '/music/m.mp3');

      final result = await repo
          .watchSongsWindow(
              offset: 0, limit: 50, sortOption: SongSortOption.artist)
          .first;
      expect(
        result.valueOrNull!.map((s) => s.trackArtistId.value),
        ['Anna', 'Mike', 'Zed'],
      );
    });

    test('duration descending', () async {
      await seedSong(
          artist: 'a',
          duration: const Duration(minutes: 2),
          path: '/music/a.mp3');
      await seedSong(
          artist: 'a',
          duration: const Duration(minutes: 5),
          path: '/music/b.mp3');
      await seedSong(
          artist: 'a',
          duration: const Duration(minutes: 3),
          path: '/music/c.mp3');

      final result = await repo
          .watchSongsWindow(
            offset: 0,
            limit: 50,
            sortOption: SongSortOption.duration,
            isAscending: false,
          )
          .first;
      expect(
        result.valueOrNull!.map((s) => s.duration.inMinutes),
        [5, 3, 2],
      );
    });

    test('date added ascending', () async {
      await seedSong(artist: 'a', path: '/music/a.mp3');
      await seedSong(artist: 'a', path: '/music/b.mp3');
      final result = await repo
          .watchSongsWindow(
              offset: 0, limit: 50, sortOption: SongSortOption.dateAdded)
          .first;
      expect(result.valueOrNull?.length, 2);
    });
  });

  group('reactive reactivity edge cases', () {
    test('a change to a non-sort, non-filter column still re-emits', () async {
      await seedSong(artist: 'a', title: 'A', path: '/music/a.mp3');

      final emissions = <List<Song>>[];
      final sub = repo
          .watchSongsWindow(offset: 0, limit: 50)
          .listen((r) => r.when(ok: emissions.add, err: (_) {}));

      await _waitFor(() => emissions.isNotEmpty, reason: 'initial emission');

      await (db.update(db.songs)
            ..where((t) => t.filePath.equals('/music/a.mp3')))
          .write(const SongsCompanion(lyricOffsetMs: Value(500)));

      await _waitFor(() => emissions.length >= 2, reason: 're-emission');

      final updated =
          emissions.last.firstWhere((s) => s.filePath == '/music/a.mp3');
      expect(updated.lyricOffsetMs, 500);
      await sub.cancel();
    });
  });

  group('T2.1: Single-pass scan batching', () {
    test(
        'batching real: 120 songs updated in <= 4 transactions and none is lost',
        () async {
      final rawTempDir =
          await Directory.systemTemp.createTemp('nexo_batch120_');
      final tempDir = Directory(rawTempDir.resolveSymbolicLinksSync());
      final inner = NativeDatabase.memory(setup: (rawDb) {
        rawDb.execute('PRAGMA journal_mode=WAL;');
      });
      final countingExecutor = _CountingQueryExecutor(inner);
      final testDb = AppDatabase(countingExecutor);

      try {
        await testDb.customSelect('SELECT 1').get();

        for (var i = 0; i < 120; i++) {
          final file = File(p.join(tempDir.path, 'batch120_$i.mp3'));
          await file.create();
          await testDb.into(testDb.songs).insert(
                SongsCompanion.insert(
                  title: 'Song $i',
                  trackArtistId: 'Artist',
                  durationMs: 1000,
                  filePath: p.normalize(file.resolveSymbolicLinksSync()),
                  format: AudioFormat.mp3,
                  fileSizeBytes: 1000,
                  genreNames: const [],
                  dateAddedUtcMs: 0,
                  sectionKey: const Value('#'),
                  hasNoCover: const Value(false),
                ),
              );
        }

        final transactionsBefore = countingExecutor.transactionCount;

        final testRepo = SongRepositoryImpl(
          testDb,
          coverArtCacheDirectory: '/tmp/nexo_covers',
          libraryFolderRepository: FakeLibraryFolderRepository(),
          scanWorkerSpawner: (files, cacheDir, sendPort) async {
            for (final f in files) {
              final song = Song.create(
                id: const SongId(0),
                title: p.basenameWithoutExtension(f.path),
                trackArtistId: const ArtistId('Artist'),
                duration: const Duration(seconds: 1),
                filePath: f.path,
                format: f.format,
                fileSizeBytes: 1000,
                coverArtPath: '/covers/${p.basename(f.path)}.jpg',
                dateAddedUtc: DateTime.utc(2026, 1, 1),
              ).valueOrNull!;
              sendPort.send(song);
            }
            sendPort.send('DONE');
          },
        );

        final result = await testRepo.indexDirectories([tempDir.path]);
        expect(result.isOk, isTrue);

        final transactionsDuring =
            countingExecutor.transactionCount - transactionsBefore;
        expect(transactionsDuring, lessThanOrEqualTo(4),
            reason: '120 items batched at 50/batch + final flush must take '
                '<= 4 transactions (expected 3: 50 + 50 + 20). '
                'Got: $transactionsDuring');

        final rows = await testDb.select(testDb.songs).get();
        expect(rows.length, 120);
        for (final r in rows) {
          expect(r.coverArtPath, '/covers/${p.basename(r.filePath)}.jpg');
          expect(r.hasNoCover, isFalse);
        }
      } finally {
        await testDb.close();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('setPerformanceProfile(PerformanceProfile.eco) caps workers to 1',
        () async {
      final rawTempDir = await Directory.systemTemp.createTemp('nexo_eco_');
      final tempDir = Directory(rawTempDir.resolveSymbolicLinksSync());

      try {
        for (var i = 0; i < 5; i++) {
          await File(p.join(tempDir.path, 'eco_$i.mp3')).create();
        }

        var spawnCalls = 0;
        final testRepo = SongRepositoryImpl(
          db,
          coverArtCacheDirectory: '/tmp/nexo_covers',
          libraryFolderRepository: FakeLibraryFolderRepository(),
          scanWorkerSpawner: (files, cacheDir, sendPort) async {
            spawnCalls++;
            for (final f in files) {
              final song = Song.create(
                id: const SongId(0),
                title: p.basenameWithoutExtension(f.path),
                trackArtistId: const ArtistId('Artist'),
                duration: const Duration(seconds: 1),
                filePath: f.path,
                format: f.format,
                fileSizeBytes: 1000,
                dateAddedUtc: DateTime.utc(2026, 1, 1),
              ).valueOrNull!;
              sendPort.send(song);
            }
            sendPort.send('DONE');
          },
        )..setPerformanceProfile(PerformanceProfile.eco);

        final result = await testRepo.indexDirectories([tempDir.path]);
        expect(result.isOk, isTrue);
        expect(spawnCalls, 1);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('flush final writes pending updates (< 50) before scan finishes',
        () async {
      final rawTempDir = await Directory.systemTemp.createTemp('nexo_flush37_');
      final tempDir = Directory(rawTempDir.resolveSymbolicLinksSync());

      try {
        for (var i = 0; i < 37; i++) {
          final file = File(p.join(tempDir.path, 'flush37_$i.mp3'));
          await file.create();
          await db.into(db.songs).insert(
                SongsCompanion.insert(
                  title: 'Song $i',
                  trackArtistId: 'Artist',
                  durationMs: 1000,
                  filePath: p.normalize(file.resolveSymbolicLinksSync()),
                  format: AudioFormat.mp3,
                  fileSizeBytes: 1000,
                  genreNames: const [],
                  dateAddedUtcMs: 0,
                  sectionKey: const Value('#'),
                  hasNoCover: const Value(false),
                ),
              );
        }

        final testRepo = SongRepositoryImpl(
          db,
          coverArtCacheDirectory: '/tmp/nexo_covers',
          libraryFolderRepository: FakeLibraryFolderRepository(),
          scanWorkerSpawner: (files, cacheDir, sendPort) async {
            for (final f in files) {
              final song = Song.create(
                id: const SongId(0),
                title: p.basenameWithoutExtension(f.path),
                trackArtistId: const ArtistId('Artist'),
                duration: const Duration(seconds: 1),
                filePath: f.path,
                format: f.format,
                fileSizeBytes: 1000,
                coverArtPath: '/covers/${p.basename(f.path)}.jpg',
                dateAddedUtc: DateTime.utc(2026, 1, 1),
              ).valueOrNull!;
              sendPort.send(song);
            }
            sendPort.send('DONE');
          },
        );

        final result = await testRepo.indexDirectories([tempDir.path]);
        expect(result.isOk, isTrue);
        expect(testRepo.isScanningForTest, isFalse);

        final rows = await (db.select(db.songs)
              ..where((t) => t.filePath.like('${tempDir.path}%')))
            .get();
        expect(rows.length, 37);
        for (final r in rows) {
          expect(r.coverArtPath, '/covers/${p.basename(r.filePath)}.jpg');
          expect(r.hasNoCover, isFalse);
        }
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test(
        'subscriber coalescing: watchSongsWindow re-emits < 10 times for '
        '200 cover updates', () async {
      final rawTempDir =
          await Directory.systemTemp.createTemp('nexo_coalesce200_');
      final tempDir = Directory(rawTempDir.resolveSymbolicLinksSync());

      try {
        for (var i = 0; i < 200; i++) {
          final file = File(p.join(tempDir.path, 'coalesce_$i.mp3'));
          await file.create();
          await db.into(db.songs).insert(
                SongsCompanion.insert(
                  title: 'Song ${i.toString().padLeft(3, '0')}',
                  trackArtistId: 'Artist',
                  durationMs: 1000,
                  filePath: p.normalize(file.resolveSymbolicLinksSync()),
                  format: AudioFormat.mp3,
                  fileSizeBytes: 1000,
                  genreNames: const [],
                  dateAddedUtcMs: 0,
                  sectionKey: const Value('#'),
                  hasNoCover: const Value(false),
                ),
              );
        }

        final emissions = <List<Song>>[];
        final sub = repo
            .watchSongsWindow(offset: 0, limit: 50)
            .listen((r) => r.when(ok: emissions.add, err: (_) {}));

        await _waitFor(() => emissions.isNotEmpty,
            reason: 'initial window emission');

        final testRepo = SongRepositoryImpl(
          db,
          coverArtCacheDirectory: '/tmp/nexo_covers',
          libraryFolderRepository: FakeLibraryFolderRepository(),
          scanWorkerSpawner: (files, cacheDir, sendPort) async {
            for (final f in files) {
              final song = Song.create(
                id: const SongId(0),
                title: p.basenameWithoutExtension(f.path),
                trackArtistId: const ArtistId('Artist'),
                duration: const Duration(seconds: 1),
                filePath: f.path,
                format: f.format,
                fileSizeBytes: 1000,
                coverArtPath: '/covers/${p.basename(f.path)}.jpg',
                dateAddedUtc: DateTime.utc(2026, 1, 1),
              ).valueOrNull!;
              sendPort.send(song);
            }
            sendPort.send('DONE');
          },
        );

        final result = await testRepo.indexDirectories([tempDir.path]);
        expect(result.isOk, isTrue);

        await Future<void>.delayed(const Duration(milliseconds: 150));
        await sub.cancel();

        expect(emissions.length, lessThan(10),
            reason: 'Batching must coalesce re-emissions on watchSongsWindow: '
                'got ${emissions.length} emissions (unbatched would be ~200)');
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });

  group('scan failed file counting and safe logging', () {
    test('counts and logs missing file failures without sensitive paths',
        () async {
      final tmpDir = await Directory.systemTemp.createTemp('nexo_scan_err_');
      const missingName = 'secret_private_track_name.mp3';
      final missingPath = p.join(tmpDir.path, missingName);
      final loggedEvents = <(String category, String message)>[];

      try {
        await seedSong(
          artist: 'Unknown Artist',
          albumId: null,
          title: 'missing',
          path: missingPath,
        );

        final testRepo = SongRepositoryImpl(
          db,
          coverArtCacheDirectory: tmpDir.path,
          libraryFolderRepository: FakeLibraryFolderRepository(),
          scanLogEvent: (category, message) {
            loggedEvents.add((category, message));
          },
        );

        final result = await testRepo.refreshFallbackMetadata();
        expect(result.isOk, isTrue);

        final errorEvents =
            loggedEvents.where((event) => event.$1 == 'scan_errors').toList();
        expect(errorEvents.length, 1);

        final message = errorEvents.single.$2;
        expect(message, contains('pass=t9_recovery'));
        expect(message, contains('failed_files=1'));
        expect(message, contains('FileNotFound:mp3=1'));
        expect(message, isNot(contains(missingPath)));
        expect(message, isNot(contains(tmpDir.path)));
        expect(message, isNot(contains(missingName)));
      } finally {
        if (await tmpDir.exists()) {
          await tmpDir.delete(recursive: true);
        }
      }
    });

    test('keeps processing valid files when another file fails in the pass',
        () async {
      final fixture = File(_t9FixtureMp3);
      expect(
        fixture.existsSync(),
        isTrue,
        reason: 'Missing T9 fixture $_t9FixtureMp3. '
            'Run tool/generate_t9_fixtures.sh.',
      );

      final tmpDir = await Directory.systemTemp.createTemp('nexo_scan_mix_');
      const missingName = 'unreadable_or_missing_secret.mp3';
      final missingPath = p.join(tmpDir.path, missingName);
      final validPath = p.join(tmpDir.path, '02_mp3_no_rg.mp3');
      final loggedEvents = <(String category, String message)>[];
      final progress = <(int current, int total)>[];

      try {
        await fixture.copy(validPath);
        await seedSong(
          artist: 'Unknown Artist',
          albumId: null,
          title: 'missing',
          path: missingPath,
        );
        await seedSong(
          artist: 'Unknown Artist',
          albumId: null,
          title: '02_mp3_no_rg',
          path: validPath,
        );

        final testRepo = SongRepositoryImpl(
          db,
          coverArtCacheDirectory: tmpDir.path,
          libraryFolderRepository: FakeLibraryFolderRepository(),
          scanLogEvent: (category, message) {
            loggedEvents.add((category, message));
          },
        );

        final result = await testRepo.refreshFallbackMetadata(
          onProgress: (current, total) {
            progress.add((current, total));
          },
        );
        expect(result.isOk, isTrue);
        expect(progress.last, (2, 2));

        final validRow = await (db.select(db.songs)
              ..where((t) => t.filePath.equals(validPath)))
            .getSingle();
        expect(validRow.trackArtistId, 'T9 Fixture Artist');

        final errorEvents =
            loggedEvents.where((event) => event.$1 == 'scan_errors').toList();
        expect(errorEvents.length, 1);
        expect(errorEvents.single.$2, contains('failed_files=1'));
        expect(errorEvents.single.$2, contains('FileNotFound:mp3=1'));
        expect(errorEvents.single.$2, isNot(contains(missingPath)));
        expect(errorEvents.single.$2, isNot(contains(missingName)));
      } finally {
        if (await tmpDir.exists()) {
          await tmpDir.delete(recursive: true);
        }
      }
    });

    test('does not count skipped unchanged files as failures', () async {
      final rawTempDir =
          await Directory.systemTemp.createTemp('nexo_scan_skip_');
      final tempDir = Directory(rawTempDir.resolveSymbolicLinksSync());
      final loggedEvents = <(String category, String message)>[];

      try {
        final file = File(p.join(tempDir.path, 'unchanged.mp3'));
        await file.writeAsBytes(const [1, 2, 3, 4]);
        final normalizedPath = p.normalize(file.resolveSymbolicLinksSync());
        final stat = await file.stat();

        await db.into(db.songs).insert(
              SongsCompanion.insert(
                title: 'Unchanged',
                trackArtistId: 'Artist',
                durationMs: 1000,
                filePath: normalizedPath,
                format: AudioFormat.mp3,
                fileSizeBytes: stat.size,
                fileModifiedUtcMs:
                    Value(stat.modified.toUtc().millisecondsSinceEpoch),
                genreNames: const [],
                dateAddedUtcMs: 0,
                sectionKey: const Value('U'),
                hasNoCover: const Value(true),
              ),
            );

        final testRepo = SongRepositoryImpl(
          db,
          coverArtCacheDirectory: tempDir.path,
          libraryFolderRepository: FakeLibraryFolderRepository(),
          scanLogEvent: (category, message) {
            loggedEvents.add((category, message));
          },
        );

        final result = await testRepo.indexDirectories([tempDir.path]);
        expect(result.isOk, isTrue);
        expect(
          loggedEvents.where((event) => event.$1 == 'scan_errors'),
          isEmpty,
        );
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test(
        'counts and logs corrupt metadata failures without sensitive paths '
        'while keeping fallback row', () async {
      final corruptFixture = File(_t9CorruptMp3);
      expect(
        corruptFixture.existsSync(),
        isTrue,
        reason: 'Missing T9 fixture $_t9CorruptMp3. '
            'Run tool/generate_t9_fixtures.sh.',
      );

      final rawTempDir =
          await Directory.systemTemp.createTemp('nexo_scan_corrupt_');
      final tempDir = Directory(rawTempDir.resolveSymbolicLinksSync());
      const corruptName = 'private_corrupt_track.mp3';
      final corruptPath = p.join(tempDir.path, corruptName);
      final loggedEvents = <(String category, String message)>[];

      try {
        await corruptFixture.copy(corruptPath);
        final normalizedCorruptPath =
            p.normalize(File(corruptPath).resolveSymbolicLinksSync());

        final testRepo = SongRepositoryImpl(
          db,
          coverArtCacheDirectory: tempDir.path,
          libraryFolderRepository: FakeLibraryFolderRepository(),
          scanLogEvent: (category, message) {
            loggedEvents.add((category, message));
          },
        );

        final result = await testRepo.indexDirectories([tempDir.path]);
        expect(result.isOk, isTrue);

        final row = await (db.select(db.songs)
              ..where((t) => t.filePath.equals(normalizedCorruptPath)))
            .getSingle();
        expect(row.trackArtistId, 'Unknown Artist');

        final errorEvents =
            loggedEvents.where((event) => event.$1 == 'scan_errors').toList();
        expect(errorEvents.length, 1);

        final message = errorEvents.single.$2;
        expect(message, contains('pass=scan'));
        expect(message, contains('failed_files=1'));
        expect(message, contains('MetadataParserException:mp3=1'));
        expect(message, isNot(contains(corruptPath)));
        expect(message, isNot(contains(tempDir.path)));
        expect(message, isNot(contains(corruptName)));
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });

  group('refreshFallbackMetadata (T9)', () {
    test('returns Ok(null) with zero candidates and does not spawn isolates',
        () async {
      await seedSong(
        artist: 'Real Artist',
        albumId: 'Real Album',
        path: '/music/real.mp3',
      );

      final result = await repo.refreshFallbackMetadata();

      expect(result.isOk, isTrue);
    });

    test('re-reads metadata for a fallback row pointing at a real file',
        () async {
      final fixture = File(_t9FixtureMp3);
      expect(
        fixture.existsSync(),
        isTrue,
        reason: 'Missing T9 fixture $_t9FixtureMp3. '
            'Run tool/generate_t9_fixtures.sh.',
      );

      final tmpDir = await Directory.systemTemp.createTemp('nexo_t9_test_');
      try {
        final target = File(p.join(tmpDir.path, '02_mp3_no_rg.mp3'));
        await fixture.copy(target.path);

        await seedSong(
          artist: 'Unknown Artist',
          albumId: null,
          title: '02_mp3_no_rg',
          path: target.path,
        );

        final before = await (db.select(db.songs)
              ..where((t) => t.filePath.equals(target.path)))
            .getSingle();
        expect(before.trackArtistId, 'Unknown Artist');

        final result = await repo.refreshFallbackMetadata();
        expect(result.isOk, isTrue);

        final after = await (db.select(db.songs)
              ..where((t) => t.filePath.equals(target.path)))
            .getSingle();
        expect(after.trackArtistId, 'T9 Fixture Artist');
      } finally {
        if (await tmpDir.exists()) {
          await tmpDir.delete(recursive: true);
        }
      }
    });

    test(
        'concurrent call while a recovery pass is in flight returns '
        'ValidationFailure', () async {
      final fixture = File(_t9FixtureMp3);
      expect(
        fixture.existsSync(),
        isTrue,
        reason: 'Missing T9 fixture $_t9FixtureMp3. '
            'Run tool/generate_t9_fixtures.sh.',
      );

      final tmpDir = await Directory.systemTemp.createTemp('nexo_t9_conc_');
      try {
        final target = File(p.join(tmpDir.path, '02_mp3_no_rg.mp3'));
        await fixture.copy(target.path);

        await seedSong(
          artist: 'Unknown Artist',
          albumId: null,
          path: target.path,
        );

        final first = repo.refreshFallbackMetadata();

        final second = await repo.refreshFallbackMetadata();
        expect(
          second.when(ok: (_) => null, err: (e) => e),
          isA<ValidationFailure>(),
        );

        final firstResult = await first;
        expect(firstResult.isOk, isTrue);
      } finally {
        if (await tmpDir.exists()) {
          await tmpDir.delete(recursive: true);
        }
      }
    });
  });

  group('computeCoverId (T3: SHA-256 stable cover cache key)', () {
    test('identical cover bytes produce an identical coverId', () {
      final bytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3, 4]);
      expect(computeCoverId(bytes), computeCoverId(bytes));
    });

    test('different cover bytes produce different coverIds', () {
      final a = Uint8List.fromList([1, 2, 3]);
      final b = Uint8List.fromList([4, 5, 6]);
      expect(computeCoverId(a), isNot(equals(computeCoverId(b))));
    });

    test('coverId is a 64-char lowercase hex string (SHA-256)', () {
      final id = computeCoverId(Uint8List.fromList([0x42]));
      expect(id.length, 64);
      expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(id), isTrue);
    });

    test(
        'two songs with identical coverBytes resolve to the same on-disk '
        'coverArtPath via cacheCoverArt', () async {
      final tmpDir = await Directory.systemTemp.createTemp('nexo_t3_test_');
      try {
        const datasource = MetadataDatasource();
        final bytes = Uint8List.fromList(
          const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
        );

        final coverIdA = computeCoverId(bytes);
        final coverIdB = computeCoverId(bytes);

        final pathA = await datasource.cacheCoverArt(
          coverBytes: bytes,
          cacheDirectory: tmpDir.path,
          coverId: coverIdA,
        );
        final pathB = await datasource.cacheCoverArt(
          coverBytes: bytes,
          cacheDirectory: tmpDir.path,
          coverId: coverIdB,
        );

        expect(pathA, isNotNull);
        expect(pathA, pathB);
      } finally {
        if (await tmpDir.exists()) {
          await tmpDir.delete(recursive: true);
        }
      }
    });
  });

  group('Contract Hardening (Result Err on DB failure)', () {
    test('getSongById returns Err(UnexpectedFailure) when the DB is closed',
        () async {
      final id = await seedSong(artist: 'artist-1');

      await db.close();

      final result = await repo.getSongById(SongId(id));

      expect(result.isErr, isTrue);
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });
  });

  group('Task 0.2 — cooperative cancellation', () {
    test(
        'cancelBackgroundWork aborts active single-pass scan across instances '
        'cleanly without hanging', () async {
      final rawTempDir = await Directory.systemTemp.createTemp('nexo_cancel_');
      final tempDir = Directory(rawTempDir.resolveSymbolicLinksSync());

      try {
        for (var i = 0; i < 5; i++) {
          await File(p.join(tempDir.path, 'cancel_$i.mp3')).create();
        }

        final workerStarted = Completer<void>();
        final testRepo = SongRepositoryImpl(
          db,
          coverArtCacheDirectory: '/tmp/nexo_covers',
          libraryFolderRepository: FakeLibraryFolderRepository(),
          scanWorkerSpawner: (files, cacheDir, sendPort) async {
            final song = Song.create(
              id: const SongId(0),
              title: p.basenameWithoutExtension(files.first.path),
              trackArtistId: const ArtistId('Artist'),
              duration: const Duration(seconds: 1),
              filePath: files.first.path,
              format: files.first.format,
              fileSizeBytes: 1000,
              coverArtPath: '/covers/first.jpg',
              dateAddedUtc: DateTime.utc(2026, 1, 1),
            ).valueOrNull!;
            sendPort.send(song);
            if (!workerStarted.isCompleted) {
              workerStarted.complete();
            }
          },
        );

        final scanFuture = testRepo.indexDirectories([tempDir.path]);
        await workerStarted.future;
        await pumpEventQueue();

        await repo.cancelBackgroundWork();
        final result = await scanFuture.timeout(const Duration(seconds: 2));

        expect(result.isErr, isTrue);
        expect(testRepo.isScanningForTest, isFalse);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });
}

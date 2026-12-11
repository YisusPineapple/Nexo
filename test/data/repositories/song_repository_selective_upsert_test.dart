import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart' show NativeDatabase;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/song_repository_impl.dart';
import 'package:nexo/domain/entities/audio_format.dart';

import '../../domain/repositories/fakes/fake_library_folder_repository.dart';

Future<SongRow> _rowFor(AppDatabase db, String filePath) {
  return (db.select(db.songs)..where((t) => t.filePath.equals(filePath)))
      .getSingle();
}

void main() {
  late Directory tempDir;
  late String cacheDir;
  late AppDatabase db;
  late SongRepositoryImpl repo;

  setUp(() async {
    final rawTempDir =
        await Directory.systemTemp.createTemp('nexo_selective_upsert_');
    tempDir = Directory(rawTempDir.resolveSymbolicLinksSync());
    cacheDir = p.join(tempDir.path, 'covers');

    db = AppDatabase(NativeDatabase.memory(setup: (rawDb) {
      rawDb.execute('PRAGMA journal_mode=WAL;');
    }));
    await db.customSelect('SELECT 1').get();

    repo = SongRepositoryImpl(
      db,
      coverArtCacheDirectory: cacheDir,
      libraryFolderRepository: FakeLibraryFolderRepository(),
      enableBackgroundCoverExtraction: false,
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
      'rescan preserves lyricOffsetMs, dateAddedUtcMs, coverArtPath, '
      'hasNoCover, and silence trim when fileSizeBytes is unchanged', () async {
    final sourceFixture = File('test/fixtures/t9_amr/01_flac_replaygain.flac');
    expect(
      sourceFixture.existsSync(),
      isTrue,
      reason: 'Missing T9 fixture: ${sourceFixture.path}',
    );

    final targetFile = File(p.join(tempDir.path, 'track.flac'));
    await sourceFixture.copy(targetFile.path);
    final canonicalPath = p.normalize(targetFile.resolveSymbolicLinksSync());
    final fileSize = targetFile.lengthSync();
    const originalDateAddedMs = 1700000000000;

    await db.into(db.songs).insert(
          SongsCompanion.insert(
            title: 'Stale Title',
            trackArtistId: 'Stale Artist',
            albumId: const Value('Stale Album'),
            durationMs: 1000,
            filePath: canonicalPath,
            format: AudioFormat.flac,
            fileSizeBytes: fileSize,
            genreNames: const [],
            coverArtPath: const Value('/tmp/cached/existing.jpg'),
            leadingSilenceMs: const Value(120),
            trailingSilenceMs: const Value(340),
            dateAddedUtcMs: originalDateAddedMs,
            lyricOffsetMs: const Value(750),
            hasNoCover: const Value(true),
            sectionKey: const Value('S'),
          ),
        );

    final result = await repo.indexDirectories([tempDir.path]);
    expect(result.isOk, isTrue);

    final row = await _rowFor(db, canonicalPath);
    expect(row.title, 'T9 Fixture');
    expect(row.trackArtistId, 'T9 Fixture Artist');
    expect(row.lyricOffsetMs, 750);
    expect(row.dateAddedUtcMs, originalDateAddedMs);
    expect(row.coverArtPath, '/tmp/cached/existing.jpg');
    expect(row.hasNoCover, isTrue);
    expect(row.leadingSilenceMs, 120);
    expect(row.trailingSilenceMs, 340);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test(
      'rescan resets hasNoCover to false when fileSizeBytes changes while '
      'preserving lyricOffsetMs and dateAddedUtcMs', () async {
    final sourceFixture = File('test/fixtures/t9_amr/01_flac_replaygain.flac');
    expect(
      sourceFixture.existsSync(),
      isTrue,
      reason: 'Missing T9 fixture: ${sourceFixture.path}',
    );

    final targetFile = File(p.join(tempDir.path, 'modified.flac'));
    await sourceFixture.copy(targetFile.path);
    final canonicalPath = p.normalize(targetFile.resolveSymbolicLinksSync());
    final actualSize = targetFile.lengthSync();
    const originalDateAddedMs = 1700000000000;

    await db.into(db.songs).insert(
          SongsCompanion.insert(
            title: 'Old Title',
            trackArtistId: 'Old Artist',
            durationMs: 1000,
            filePath: canonicalPath,
            format: AudioFormat.flac,
            fileSizeBytes: actualSize - 100,
            genreNames: const [],
            coverArtPath: const Value(null),
            dateAddedUtcMs: originalDateAddedMs,
            lyricOffsetMs: const Value(420),
            hasNoCover: const Value(true),
            sectionKey: const Value('O'),
          ),
        );

    final result = await repo.indexDirectories([tempDir.path]);
    expect(result.isOk, isTrue);

    final row = await _rowFor(db, canonicalPath);
    expect(row.fileSizeBytes, actualSize);
    expect(row.hasNoCover, isFalse);
    expect(row.lyricOffsetMs, 420);
    expect(row.dateAddedUtcMs, originalDateAddedMs);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('scanning a new file inserts a complete row with initial defaults',
      () async {
    final sourceFixture = File('test/fixtures/t9_amr/01_flac_replaygain.flac');
    expect(
      sourceFixture.existsSync(),
      isTrue,
      reason: 'Missing T9 fixture: ${sourceFixture.path}',
    );

    final targetFile = File(p.join(tempDir.path, 'fresh.flac'));
    await sourceFixture.copy(targetFile.path);
    final canonicalPath = p.normalize(targetFile.resolveSymbolicLinksSync());

    final result = await repo.indexDirectories([tempDir.path]);
    expect(result.isOk, isTrue);

    final row = await _rowFor(db, canonicalPath);
    expect(row.title, 'T9 Fixture');
    expect(row.dateAddedUtcMs, greaterThan(0));
    expect(row.coverArtPath, isNull);
    expect(row.hasNoCover, isFalse);
    expect(row.lyricOffsetMs, 0);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test(
      'clearCoverArtCache deletes disk cache and resets coverArtPath and '
      'hasNoCover while preserving lyricOffsetMs and dateAddedUtcMs', () async {
    await Directory(cacheDir).create(recursive: true);
    final cachedFile = File(p.join(cacheDir, 'cover_abc.jpg'));
    await cachedFile.writeAsBytes([1, 2, 3, 4]);

    await db.into(db.songs).insert(
          SongsCompanion.insert(
            title: 'Song A',
            trackArtistId: 'Artist A',
            durationMs: 1000,
            filePath: '/music/a.flac',
            format: AudioFormat.flac,
            fileSizeBytes: 1000,
            genreNames: const [],
            coverArtPath: Value(cachedFile.path),
            dateAddedUtcMs: 1700000000000,
            lyricOffsetMs: const Value(300),
            hasNoCover: const Value(false),
            sectionKey: const Value('S'),
          ),
        );
    await db.into(db.songs).insert(
          SongsCompanion.insert(
            title: 'Song B',
            trackArtistId: 'Artist B',
            durationMs: 1000,
            filePath: '/music/b.flac',
            format: AudioFormat.flac,
            fileSizeBytes: 1000,
            genreNames: const [],
            coverArtPath: const Value(null),
            dateAddedUtcMs: 1700000001000,
            lyricOffsetMs: const Value(-150),
            hasNoCover: const Value(true),
            sectionKey: const Value('S'),
          ),
        );

    final result = await repo.clearCoverArtCache();
    expect(result.isOk, isTrue);
    expect(Directory(cacheDir).existsSync(), isFalse);
    expect(cachedFile.existsSync(), isFalse);

    final rowA = await _rowFor(db, '/music/a.flac');
    expect(rowA.coverArtPath, isNull);
    expect(rowA.hasNoCover, isFalse);
    expect(rowA.lyricOffsetMs, 300);
    expect(rowA.dateAddedUtcMs, 1700000000000);

    final rowB = await _rowFor(db, '/music/b.flac');
    expect(rowB.coverArtPath, isNull);
    expect(rowB.hasNoCover, isFalse);
    expect(rowB.lyricOffsetMs, -150);
    expect(rowB.dateAddedUtcMs, 1700000001000);
  });

  test(
      'clearCoverArtCache resets DB cover flags even when cache directory '
      'is absent on disk', () async {
    await db.into(db.songs).insert(
          SongsCompanion.insert(
            title: 'Song C',
            trackArtistId: 'Artist C',
            durationMs: 1000,
            filePath: '/music/c.flac',
            format: AudioFormat.flac,
            fileSizeBytes: 1000,
            genreNames: const [],
            coverArtPath: const Value('/tmp/missing_dir/stale.jpg'),
            dateAddedUtcMs: 1700000002000,
            hasNoCover: const Value(false),
            sectionKey: const Value('S'),
          ),
        );

    final result = await repo.clearCoverArtCache();
    expect(result.isOk, isTrue);

    final rowC = await _rowFor(db, '/music/c.flac');
    expect(rowC.coverArtPath, isNull);
    expect(rowC.hasNoCover, isFalse);
  });

  test('clearCoverArtCache leaves disk cache untouched when DB write fails',
      () async {
    final isolatedCacheDir = p.join(tempDir.path, 'isolated_covers');
    await Directory(isolatedCacheDir).create(recursive: true);
    final keepFile = File(p.join(isolatedCacheDir, 'keep.jpg'));
    await keepFile.writeAsBytes([9, 8, 7]);

    final localDb = AppDatabase(NativeDatabase.memory());
    await localDb.customSelect('SELECT 1').get();
    final localRepo = SongRepositoryImpl(
      localDb,
      coverArtCacheDirectory: isolatedCacheDir,
      libraryFolderRepository: FakeLibraryFolderRepository(),
      enableBackgroundCoverExtraction: false,
    );
    await localDb.close();

    final result = await localRepo.clearCoverArtCache();
    expect(result.isErr, isTrue);
    expect(keepFile.existsSync(), isTrue);
  });
}

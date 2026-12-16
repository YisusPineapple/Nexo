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
  late FakeLibraryFolderRepository folderRepo;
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

    folderRepo = FakeLibraryFolderRepository();
    repo = SongRepositoryImpl(
      db,
      coverArtCacheDirectory: cacheDir,
      libraryFolderRepository: folderRepo,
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
    expect(sourceFixture.existsSync(), isTrue);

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
    expect(row.fileModifiedUtcMs, greaterThan(0));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test(
      'incremental rescan skips unchanged songs and only parses newly added '
      'files', () async {
    final firstFixture = File('test/fixtures/t9_amr/01_flac_replaygain.flac');
    final secondFixture = File('test/fixtures/t9_amr/10_with_cover.flac');
    expect(firstFixture.existsSync(), isTrue);
    expect(secondFixture.existsSync(), isTrue);

    final existingFile = File(p.join(tempDir.path, 'existing.flac'));
    await firstFixture.copy(existingFile.path);
    final existingPath = p.normalize(existingFile.resolveSymbolicLinksSync());

    final initialResult = await repo.indexDirectories([tempDir.path]);
    expect(initialResult.isOk, isTrue);

    await (db.update(db.songs)..where((t) => t.filePath.equals(existingPath)))
        .write(const SongsCompanion(title: Value('Sentinel Unchanged')));

    final newFile = File(p.join(tempDir.path, 'added.flac'));
    await secondFixture.copy(newFile.path);
    final newPath = p.normalize(newFile.resolveSymbolicLinksSync());

    final incrementalResult = await repo.indexDirectories([tempDir.path]);
    expect(incrementalResult.isOk, isTrue);

    final existingRow = await _rowFor(db, existingPath);
    expect(
      existingRow.title,
      'Sentinel Unchanged',
      reason: 'Unchanged file must be skipped during incremental scan.',
    );

    final addedRow = await _rowFor(db, newPath);
    expect(addedRow.title, 'T9 Fixture');
    expect(addedRow.coverArtPath, isNotNull);
    expect(addedRow.fileModifiedUtcMs, greaterThan(0));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test(
      'refresh(forceFullRescan: true) re-parses unchanged files even when '
      'size and mtime match', () async {
    final fixture = File('test/fixtures/t9_amr/01_flac_replaygain.flac');
    expect(fixture.existsSync(), isTrue);

    final targetFile = File(p.join(tempDir.path, 'force_full.flac'));
    await fixture.copy(targetFile.path);
    final canonicalPath = p.normalize(targetFile.resolveSymbolicLinksSync());

    await folderRepo.addIndexedFolder(tempDir.path);
    final initialResult = await repo.refresh(forceFullRescan: false);
    expect(initialResult.isOk, isTrue);

    await (db.update(db.songs)..where((t) => t.filePath.equals(canonicalPath)))
        .write(const SongsCompanion(title: Value('Sentinel Unchanged')));

    final incrementalResult = await repo.refresh(forceFullRescan: false);
    expect(incrementalResult.isOk, isTrue);
    expect((await _rowFor(db, canonicalPath)).title, 'Sentinel Unchanged');

    final fullResult = await repo.refresh(forceFullRescan: true);
    expect(fullResult.isOk, isTrue);
    expect((await _rowFor(db, canonicalPath)).title, 'T9 Fixture');
  }, timeout: const Timeout(Duration(seconds: 60)));

  test(
      'incremental rescan re-parses tags when fileModifiedUtcMs changes even '
      'when fileSizeBytes is unchanged', () async {
    final sourceFixture = File('test/fixtures/t9_amr/01_flac_replaygain.flac');
    expect(sourceFixture.existsSync(), isTrue);

    final targetFile = File(p.join(tempDir.path, 'edited_mtime.flac'));
    await sourceFixture.copy(targetFile.path);
    final canonicalPath = p.normalize(targetFile.resolveSymbolicLinksSync());

    await repo.indexDirectories([tempDir.path]);
    final initialRow = await _rowFor(db, canonicalPath);

    await (db.update(db.songs)..where((t) => t.id.equals(initialRow.id)))
        .write(const SongsCompanion(title: Value('Outdated Title')));

    final updatedMtime = DateTime.fromMillisecondsSinceEpoch(
      initialRow.fileModifiedUtcMs + 10000,
      isUtc: true,
    );
    await targetFile.setLastModified(updatedMtime);

    final rescanResult = await repo.indexDirectories([tempDir.path]);
    expect(rescanResult.isOk, isTrue);

    final refreshedRow = await _rowFor(db, canonicalPath);
    expect(refreshedRow.title, 'T9 Fixture');
    expect(refreshedRow.fileModifiedUtcMs, isNot(initialRow.fileModifiedUtcMs));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test(
      'rescan re-extracts cover art and updates cover state when fileSizeBytes '
      'changes while preserving lyricOffsetMs and dateAddedUtcMs', () async {
    final coverFixture = File('test/fixtures/t9_amr/10_with_cover.flac');
    final coverlessFixture =
        File('test/fixtures/t9_amr/01_flac_replaygain.flac');
    expect(coverFixture.existsSync(), isTrue);
    expect(coverlessFixture.existsSync(), isTrue);

    final modifiedWithCover =
        File(p.join(tempDir.path, 'modified_with_cover.flac'));
    await coverFixture.copy(modifiedWithCover.path);
    final withCoverPath =
        p.normalize(modifiedWithCover.resolveSymbolicLinksSync());
    final withCoverSize = modifiedWithCover.lengthSync();

    final modifiedCoverless =
        File(p.join(tempDir.path, 'modified_coverless.flac'));
    await coverlessFixture.copy(modifiedCoverless.path);
    final coverlessPath =
        p.normalize(modifiedCoverless.resolveSymbolicLinksSync());
    final coverlessSize = modifiedCoverless.lengthSync();

    const originalDateAddedMs = 1700000000000;

    await db.into(db.songs).insert(
          SongsCompanion.insert(
            title: 'Old With Cover',
            trackArtistId: 'Old Artist',
            durationMs: 1000,
            filePath: withCoverPath,
            format: AudioFormat.flac,
            fileSizeBytes: withCoverSize - 100,
            genreNames: const [],
            coverArtPath: const Value(null),
            dateAddedUtcMs: originalDateAddedMs,
            lyricOffsetMs: const Value(420),
            hasNoCover: const Value(true),
            sectionKey: const Value('O'),
          ),
        );

    await db.into(db.songs).insert(
          SongsCompanion.insert(
            title: 'Old Coverless',
            trackArtistId: 'Old Artist',
            durationMs: 1000,
            filePath: coverlessPath,
            format: AudioFormat.flac,
            fileSizeBytes: coverlessSize - 100,
            genreNames: const [],
            coverArtPath: const Value('/tmp/cached/stale.jpg'),
            dateAddedUtcMs: originalDateAddedMs,
            lyricOffsetMs: const Value(150),
            hasNoCover: const Value(false),
            sectionKey: const Value('O'),
          ),
        );

    final result = await repo.indexDirectories([tempDir.path]);
    expect(result.isOk, isTrue);

    final rowWithCover = await _rowFor(db, withCoverPath);
    expect(rowWithCover.fileSizeBytes, withCoverSize);
    expect(rowWithCover.coverArtPath, isNotNull);
    expect(File(rowWithCover.coverArtPath!).existsSync(), isTrue);
    expect(rowWithCover.hasNoCover, isFalse);
    expect(rowWithCover.lyricOffsetMs, 420);
    expect(rowWithCover.dateAddedUtcMs, originalDateAddedMs);

    final rowCoverless = await _rowFor(db, coverlessPath);
    expect(rowCoverless.fileSizeBytes, coverlessSize);
    expect(rowCoverless.coverArtPath, isNull);
    expect(rowCoverless.hasNoCover, isTrue);
    expect(rowCoverless.lyricOffsetMs, 150);
    expect(rowCoverless.dateAddedUtcMs, originalDateAddedMs);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test(
      'scanning new files inserts complete rows with cover state in a single '
      'pass', () async {
    final coverFixture = File('test/fixtures/t9_amr/10_with_cover.flac');
    final coverlessFixture =
        File('test/fixtures/t9_amr/01_flac_replaygain.flac');
    expect(coverFixture.existsSync(), isTrue);
    expect(coverlessFixture.existsSync(), isTrue);

    final freshWithCover = File(p.join(tempDir.path, 'fresh_with_cover.flac'));
    await coverFixture.copy(freshWithCover.path);
    final withCoverPath =
        p.normalize(freshWithCover.resolveSymbolicLinksSync());

    final freshCoverless = File(p.join(tempDir.path, 'fresh_coverless.flac'));
    await coverlessFixture.copy(freshCoverless.path);
    final coverlessPath =
        p.normalize(freshCoverless.resolveSymbolicLinksSync());

    final result = await repo.indexDirectories([tempDir.path]);
    expect(result.isOk, isTrue);

    final rowWithCover = await _rowFor(db, withCoverPath);
    expect(rowWithCover.title, 'T9 Fixture');
    expect(rowWithCover.dateAddedUtcMs, greaterThan(0));
    expect(rowWithCover.fileModifiedUtcMs, greaterThan(0));
    expect(rowWithCover.coverArtPath, isNotNull);
    expect(File(rowWithCover.coverArtPath!).existsSync(), isTrue);
    expect(rowWithCover.hasNoCover, isFalse);
    expect(rowWithCover.lyricOffsetMs, 0);

    final rowCoverless = await _rowFor(db, coverlessPath);
    expect(rowCoverless.title, 'T9 Fixture');
    expect(rowCoverless.coverArtPath, isNull);
    expect(rowCoverless.hasNoCover, isTrue);
    expect(rowCoverless.lyricOffsetMs, 0);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test(
      'clearCoverArtCache followed by rescan re-extracts covers while '
      'preserving lyricOffsetMs and dateAddedUtcMs', () async {
    final coverFixture = File('test/fixtures/t9_amr/10_with_cover.flac');
    expect(coverFixture.existsSync(), isTrue);

    final targetFile = File(p.join(tempDir.path, 'reextract.flac'));
    await coverFixture.copy(targetFile.path);
    final canonicalPath = p.normalize(targetFile.resolveSymbolicLinksSync());

    await repo.indexDirectories([tempDir.path]);
    final initialRow = await _rowFor(db, canonicalPath);
    expect(initialRow.coverArtPath, isNotNull);

    await (db.update(db.songs)..where((t) => t.id.equals(initialRow.id)))
        .write(const SongsCompanion(lyricOffsetMs: Value(640)));

    final clearResult = await repo.clearCoverArtCache();
    expect(clearResult.isOk, isTrue);
    expect(Directory(cacheDir).existsSync(), isFalse);

    final rescanResult = await repo.indexDirectories([tempDir.path]);
    expect(rescanResult.isOk, isTrue);

    final restoredRow = await _rowFor(db, canonicalPath);
    expect(restoredRow.coverArtPath, isNotNull);
    expect(File(restoredRow.coverArtPath!).existsSync(), isTrue);
    expect(restoredRow.hasNoCover, isFalse);
    expect(restoredRow.lyricOffsetMs, 640);
    expect(restoredRow.dateAddedUtcMs, initialRow.dateAddedUtcMs);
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
    );
    await localDb.close();

    final result = await localRepo.clearCoverArtCache();
    expect(result.isErr, isTrue);
    expect(keepFile.existsSync(), isTrue);
  });
}

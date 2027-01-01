import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/app_preferences_repository_impl.dart';
import 'package:nexo/data/repositories/backup_repository_impl.dart';
import 'package:nexo/domain/entities/app_preferences.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/backup_progress.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Patches Central Directory POSIX `externalFileAttributes` (S_IFLNK 0120777)
/// for [entryName] so `ZipDecoder` decodes the entry as a real symlink.
Uint8List _patchCentralDirAsSymlink(Uint8List zipBytes, String entryName) {
  final out = Uint8List.fromList(zipBytes);
  final nameBytes = utf8.encode(entryName);
  var patched = false;

  for (var i = 0; i <= out.length - 46; i++) {
    if (out[i] == 0x50 &&
        out[i + 1] == 0x4B &&
        out[i + 2] == 0x01 &&
        out[i + 3] == 0x02) {
      final nameLen = out[i + 28] | (out[i + 29] << 8);
      if (nameLen == nameBytes.length && i + 46 + nameLen <= out.length) {
        final candidate = out.sublist(i + 46, i + 46 + nameLen);
        if (utf8.decode(candidate, allowMalformed: true) == entryName) {
          out[i + 5] = 3; // UNIX versionMadeBy
          out[i + 38] = 0x00;
          out[i + 39] = 0x00;
          out[i + 40] = 0xFF;
          out[i + 41] = 0xA1; // (0120777 << 16) little-endian
          patched = true;
        }
      }
    }
  }

  expect(patched, isTrue, reason: 'Central directory entry not found.');
  return out;
}

/// Reads Central Directory compression methods (`0` = STORE, `8` = DEFLATE)
/// keyed by entry name.
Map<String, int> _readCentralDirCompressionMethods(Uint8List zipBytes) {
  final methods = <String, int>{};
  for (var i = 0; i <= zipBytes.length - 46; i++) {
    if (zipBytes[i] == 0x50 &&
        zipBytes[i + 1] == 0x4B &&
        zipBytes[i + 2] == 0x01 &&
        zipBytes[i + 3] == 0x02) {
      final method = zipBytes[i + 10] | (zipBytes[i + 11] << 8);
      final nameLen = zipBytes[i + 28] | (zipBytes[i + 29] << 8);
      if (nameLen > 0 && i + 46 + nameLen <= zipBytes.length) {
        final name = utf8.decode(
          zipBytes.sublist(i + 46, i + 46 + nameLen),
          allowMalformed: true,
        );
        methods[name] = method;
      }
    }
  }
  return methods;
}

void main() {
  late Directory supportDir;
  late Directory exportDir;
  late File dbFile;
  late AppDatabase db;
  late BackupRepositoryImpl repo;

  setUp(() async {
    supportDir = await Directory.systemTemp.createTemp('nexo_backup_support_');
    exportDir = await Directory.systemTemp.createTemp('nexo_backup_export_');
    dbFile = File(p.join(supportDir.path, 'nexo.sqlite'));
    db = AppDatabase(openConnection(dbFile));
    await db.customSelect('SELECT 1').get();
    repo = BackupRepositoryImpl(db, supportDir.path);
  });

  tearDown(() async {
    await db.close();
    if (await supportDir.exists()) {
      await supportDir.delete(recursive: true);
    }
    if (await exportDir.exists()) {
      await exportDir.delete(recursive: true);
    }
  });

  Future<void> seedSong(
    String title,
    String filePath, {
    String? coverArtPath,
    bool hasNoCover = false,
  }) async {
    await db.into(db.songs).insert(
          SongsCompanion.insert(
            title: title,
            trackArtistId: 'Artist 1',
            durationMs: 180000,
            filePath: filePath,
            format: AudioFormat.mp3,
            fileSizeBytes: 1024,
            genreNames: const ['Test'],
            coverArtPath: Value(coverArtPath),
            hasNoCover: Value(hasNoCover),
            dateAddedUtcMs: 0,
          ),
        );
  }

  Future<void> seedPlaylist(String id, String name) async {
    await db.into(db.playlists).insert(
          PlaylistsCompanion.insert(
            id: id,
            name: name,
            dateCreatedUtcMs: 0,
          ),
        );
  }

  Future<File> buildValidSqliteFile(
    String filename, {
    required String songTitle,
    int? userVersion,
    String? coverArtPath,
    bool hasNoCover = false,
  }) async {
    final stagingDir =
        await Directory.systemTemp.createTemp('nexo_valid_sqlite_');
    final file = File(p.join(stagingDir.path, filename));
    final tempDb = AppDatabase(openConnection(file));
    try {
      await tempDb.customSelect('SELECT 1').get();
      await tempDb.into(tempDb.songs).insert(
            SongsCompanion.insert(
              title: songTitle,
              trackArtistId: 'Restored Artist',
              durationMs: 120000,
              filePath: '/music/$songTitle.mp3',
              format: AudioFormat.mp3,
              fileSizeBytes: 2048,
              genreNames: const [],
              coverArtPath: Value(coverArtPath),
              hasNoCover: Value(hasNoCover),
              dateAddedUtcMs: 0,
            ),
          );
      if (userVersion != null) {
        await tempDb.customStatement('PRAGMA user_version = $userVersion;');
      }
      await tempDb.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');
    } finally {
      await tempDb.close();
    }
    return file;
  }

  File writeZipFromArchive(Archive archive, String name) {
    final encoded = ZipEncoder().encode(archive)!;
    final zipFile = File(p.join(exportDir.path, name));
    zipFile.writeAsBytesSync(encoded, flush: true);
    return zipFile;
  }

  group('Task 0.2 — SQLite probe & backup creation', () {
    test(
        'probe: bundled sqlite3 supports VACUUM INTO from active WAL DB and '
        'produces an integrity-checked standalone snapshot', () async {
      await seedSong('Original Song', '/music/original.mp3');

      final versionRow =
          await db.customSelect('SELECT sqlite_version() AS v').getSingle();
      final version = versionRow.data['v'] as String;
      final parts = version.split('.').map(int.parse).toList();
      final supportsVacuumInto =
          parts[0] > 3 || (parts[0] == 3 && parts[1] >= 27);
      expect(supportsVacuumInto, isTrue, reason: 'SQLite version was $version');

      final snapshotPath = p.join(exportDir.path, 'vacuum_snapshot.sqlite');
      await db.customStatement('VACUUM INTO ?', [snapshotPath]);

      final ro = sqlite.sqlite3.open(
        snapshotPath,
        mode: sqlite.OpenMode.readOnly,
      );
      try {
        final integrity = ro.select('PRAGMA integrity_check;');
        expect(integrity.first['integrity_check'], 'ok');
        final count = ro.select('SELECT COUNT(*) AS n FROM songs;');
        expect(count.first['n'], 1);
      } finally {
        ro.close();
      }
    });

    test(
        'createBackup(includeCovers: false) includes full DB (songs, '
        'playlists, preferences) and omits covers/', () async {
      await seedSong('Original Song', '/music/original.mp3');
      await seedPlaylist('pl1', 'Roadtrip');
      await AppPreferencesRepositoryImpl(db).savePreferences(
        AppPreferences.defaults.copyWith(themeMode: AppThemeMode.dark),
      );
      final coversDir = Directory(p.join(supportDir.path, 'covers'))
        ..createSync(recursive: true);
      File(p.join(coversDir.path, 'cover1.jpg')).writeAsBytesSync([1, 2, 3]);

      final result = await repo.createBackup(
        includeCovers: false,
        destinationDirectory: exportDir.path,
      );

      expect(result.isOk, isTrue);
      final zipBytes = File(result.valueOrNull!).readAsBytesSync();
      final decoded = ZipDecoder().decodeBytes(zipBytes);
      expect(decoded.findFile('nexo.sqlite'), isNotNull);
      expect(decoded.findFile('covers/cover1.jpg'), isNull);

      final extracted = File(p.join(exportDir.path, 'extracted_char.sqlite'));
      extracted.writeAsBytesSync(
          decoded.findFile('nexo.sqlite')!.content as List<int>);
      final ro = sqlite.sqlite3.open(
        extracted.path,
        mode: sqlite.OpenMode.readOnly,
      );
      try {
        expect(ro.select('SELECT COUNT(*) AS n FROM playlists;').first['n'], 1);
        expect(
          ro
              .select(
                  'SELECT theme_mode FROM app_preferences_table WHERE id = 0;')
              .first['theme_mode'],
          'dark',
        );
      } finally {
        ro.close();
      }
    });

    test(
        'createBackup(includeCovers: true) bundles covers with STORE, '
        'compresses nexo.sqlite, and emits progress stages', () async {
      await seedSong('Original Song', '/music/original.mp3');
      final coversDir = Directory(p.join(supportDir.path, 'covers'))
        ..createSync(recursive: true);
      File(p.join(coversDir.path, 'abc.jpg')).writeAsBytesSync([9, 8, 7]);
      File(p.join(coversDir.path, 'def.png')).writeAsBytesSync([4, 5, 6]);

      final events = <BackupProgress>[];
      final result = await repo.createBackup(
        includeCovers: true,
        destinationDirectory: exportDir.path,
        onProgress: events.add,
      );

      expect(result.isOk, isTrue);
      final zipBytes = File(result.valueOrNull!).readAsBytesSync();
      final decoded = ZipDecoder().decodeBytes(zipBytes);
      expect(decoded.findFile('nexo.sqlite'), isNotNull);
      expect(decoded.findFile('covers/abc.jpg'), isNotNull);
      expect(decoded.findFile('covers/def.png'), isNotNull);

      final methods = _readCentralDirCompressionMethods(zipBytes);
      expect(methods['nexo.sqlite'], 8); // DEFLATE
      expect(methods['covers/abc.jpg'], 0); // STORE
      expect(methods['covers/def.png'], 0); // STORE

      expect(
        events.map((e) => e.stage).toSet(),
        containsAll(const [
          BackupStage.preparingSnapshot,
          BackupStage.archiving,
          BackupStage.finalizingArchive,
        ]),
      );
      final lastArchiving =
          events.lastWhere((e) => e.stage == BackupStage.archiving);
      expect(lastArchiving.completed, 3);
      expect(lastArchiving.total, 3);
    });

    test('createBackup returns ValidationFailure when nexo.sqlite is missing',
        () async {
      final emptySupport =
          await Directory.systemTemp.createTemp('nexo_empty_support_');
      try {
        final emptyRepo = BackupRepositoryImpl(db, emptySupport.path);
        final result = await emptyRepo.createBackup(
          includeCovers: true,
          destinationDirectory: exportDir.path,
        );

        expect(result.isErr, isTrue);
        expect(
          result.when(ok: (_) => null, err: (e) => e),
          isA<ValidationFailure>(),
        );
      } finally {
        await emptySupport.delete(recursive: true);
      }
    });

    test(
        'createBackup preserves committed writes even while a concurrent WAL '
        'reader blocks PASSIVE checkpointing', () async {
      await seedSong('Song Before Lock', '/music/before.mp3');
      await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');

      final reader = sqlite.sqlite3.open(
        dbFile.path,
        mode: sqlite.OpenMode.readOnly,
      );
      try {
        reader.execute('BEGIN;');
        expect(reader.select('SELECT COUNT(*) AS n FROM songs;').first['n'], 1);

        await seedSong('Song During Lock', '/music/during.mp3');

        final result = await repo.createBackup(
          includeCovers: false,
          destinationDirectory: exportDir.path,
        );
        expect(result.isOk, isTrue);

        final decoded = ZipDecoder()
            .decodeBytes(File(result.valueOrNull!).readAsBytesSync());
        final dbEntry = decoded.findFile('nexo.sqlite');
        expect(dbEntry, isNotNull);

        final snapPath = p.join(exportDir.path, 'wal_backup_check.sqlite');
        File(snapPath).writeAsBytesSync(dbEntry!.content as List<int>);

        final checkRo = sqlite.sqlite3.open(
          snapPath,
          mode: sqlite.OpenMode.readOnly,
        );
        try {
          expect(
            checkRo.select('PRAGMA integrity_check;').first['integrity_check'],
            'ok',
          );
          expect(
            checkRo.select('SELECT COUNT(*) AS n FROM songs;').first['n'],
            2,
          );
        } finally {
          checkRo.close();
        }
      } finally {
        reader.execute('COMMIT;');
        reader.close();
      }
    });

    test(
        'createBackup hygiene: produces immediately readable ZIP and leaves '
        'no temp sqlite files in destinationDirectory', () async {
      await seedSong('Original Song', '/music/original.mp3');

      final result = await repo.createBackup(
        includeCovers: false,
        destinationDirectory: exportDir.path,
      );

      expect(result.isOk, isTrue);
      final files = exportDir.listSync().whereType<File>().toList();
      expect(files.where((f) => f.path.endsWith('.sqlite')), isEmpty);
      expect(files.single.path, result.valueOrNull);
      expect(
        Directory(p.join(supportDir.path, 'temp_backup')).existsSync(),
        isFalse,
      );

      final decoded = ZipDecoder().decodeBytes(files.single.readAsBytesSync());
      expect(decoded.findFile('nexo.sqlite'), isNotNull);
    });
  });

  group('Task 0.2 — Restore validation, ZIP safety, and rollback', () {
    test(
        'rejects non-SQLite nexo.sqlite without closing _db or overwriting '
        'current DB', () async {
      await seedSong('Original Song', '/music/original.mp3');

      final garbage = utf8.encode('NOT A SQLITE DATABASE');
      final archive = Archive()
        ..addFile(ArchiveFile('nexo.sqlite', garbage.length, garbage));
      final badZip = writeZipFromArchive(archive, 'corrupt_sqlite.zip');

      final result = await repo.restoreBackup(badZip.path);

      expect(result.isErr, isTrue);
      final songs = await db.select(db.songs).get();
      expect(songs.map((s) => s.title), ['Original Song']);
    });

    test(
        'rejects SQLite backup with user_version > current schemaVersion '
        'without closing _db', () async {
      await seedSong('Original Song', '/music/original.mp3');

      final futureDb = await buildValidSqliteFile(
        'nexo.sqlite',
        songTitle: 'Future Song',
        userVersion: 999,
      );
      try {
        final bytes = futureDb.readAsBytesSync();
        final archive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', bytes.length, bytes));
        final zip = writeZipFromArchive(archive, 'future_schema.zip');

        final result = await repo.restoreBackup(zip.path);

        expect(result.isErr, isTrue);
        final songs = await db.select(db.songs).get();
        expect(songs.map((s) => s.title), ['Original Song']);
      } finally {
        await futureDb.parent.delete(recursive: true);
      }
    });

    test('rejects valid SQLite file that lacks Nexo schema tables', () async {
      await seedSong('Original Song', '/music/original.mp3');

      final rawDir = await Directory.systemTemp.createTemp('nexo_wrong_db_');
      try {
        final wrongDbFile = File(p.join(rawDir.path, 'nexo.sqlite'));
        final raw = sqlite.sqlite3.open(wrongDbFile.path);
        raw.execute('CREATE TABLE unrelated (x INTEGER);');
        raw.execute('PRAGMA user_version = 22;');
        raw.close();

        final bytes = wrongDbFile.readAsBytesSync();
        final archive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', bytes.length, bytes));
        final zip = writeZipFromArchive(archive, 'wrong_tables.zip');

        final result = await repo.restoreBackup(zip.path);

        expect(result.isErr, isTrue);
        final songs = await db.select(db.songs).get();
        expect(songs.map((s) => s.title), ['Original Song']);
      } finally {
        await rawDir.delete(recursive: true);
      }
    });

    test(
        'rejects ZIP with ../ traversal entry without writing outside temp or '
        'modifying DB', () async {
      await seedSong('Original Song', '/music/original.mp3');

      final validDb = await buildValidSqliteFile(
        'nexo.sqlite',
        songTitle: 'Restored Song',
      );
      try {
        final dbBytes = validDb.readAsBytesSync();
        final evilBytes = utf8.encode('escaped');
        final archive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', dbBytes.length, dbBytes))
          ..addFile(ArchiveFile('../escaped.txt', evilBytes.length, evilBytes));
        final zip = writeZipFromArchive(archive, 'traversal.zip');

        final result = await repo.restoreBackup(zip.path);

        expect(result.isErr, isTrue);
        expect(
          File(p.join(supportDir.path, 'escaped.txt')).existsSync(),
          isFalse,
        );
        final songs = await db.select(db.songs).get();
        expect(songs.map((s) => s.title), ['Original Song']);
      } finally {
        await validDb.parent.delete(recursive: true);
      }
    });

    test(
        'rejects ZIP containing disallowed extra entries (e.g. nexo.sqlite-wal)',
        () async {
      await seedSong('Original Song', '/music/original.mp3');

      final validDb = await buildValidSqliteFile(
        'nexo.sqlite',
        songTitle: 'Restored Song',
      );
      try {
        final dbBytes = validDb.readAsBytesSync();
        final archive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', dbBytes.length, dbBytes))
          ..addFile(ArchiveFile('nexo.sqlite-wal', 4, [1, 2, 3, 4]));
        final zip = writeZipFromArchive(archive, 'extra_wal_entry.zip');

        final result = await repo.restoreBackup(zip.path);

        expect(result.isErr, isTrue);
        final songs = await db.select(db.songs).get();
        expect(songs.map((s) => s.title), ['Original Song']);
      } finally {
        await validDb.parent.delete(recursive: true);
      }
    });

    test(
        'rejects ZIP containing a symlink entry without extracting or '
        'modifying DB', () async {
      await seedSong('Original Song', '/music/original.mp3');

      final validDb = await buildValidSqliteFile(
        'nexo.sqlite',
        songTitle: 'Restored Song',
      );
      try {
        final dbBytes = validDb.readAsBytesSync();
        final linkTarget = utf8.encode('/etc/passwd');
        final archive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', dbBytes.length, dbBytes))
          ..addFile(
            ArchiveFile('covers/evil_link', linkTarget.length, linkTarget),
          );
        final rawZipBytes = Uint8List.fromList(ZipEncoder().encode(archive)!);
        final symlinkZipBytes =
            _patchCentralDirAsSymlink(rawZipBytes, 'covers/evil_link');

        final decodedCheck = ZipDecoder().decodeBytes(symlinkZipBytes);
        expect(
          decodedCheck.files.any((f) => f.isSymbolicLink),
          isTrue,
          reason: 'Patched central directory entry must decode as symlink.',
        );

        final zip = File(p.join(exportDir.path, 'symlink.zip'))
          ..writeAsBytesSync(symlinkZipBytes, flush: true);

        final result = await repo.restoreBackup(zip.path);

        expect(result.isErr, isTrue);
        final songs = await db.select(db.songs).get();
        expect(songs.map((s) => s.title), ['Original Song']);
      } finally {
        await validDb.parent.delete(recursive: true);
      }
    });

    test(
        'rejects ZIP whose nexo.sqlite payload is corrupted inside deflate '
        'stream', () async {
      await seedSong('Original Song', '/music/original.mp3');

      final validDb = await buildValidSqliteFile(
        'nexo.sqlite',
        songTitle: 'Restored Song',
      );
      try {
        final dbBytes = validDb.readAsBytesSync();
        final archive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', dbBytes.length, dbBytes));
        final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive)!);

        expect(zipBytes.length, greaterThan(120));
        for (var i = 60; i < 90; i++) {
          zipBytes[i] = zipBytes[i] ^ 0xFF;
        }
        final zip = File(p.join(exportDir.path, 'corrupt_deflate.zip'))
          ..writeAsBytesSync(zipBytes, flush: true);

        final result = await repo.restoreBackup(zip.path);

        expect(result.isErr, isTrue);
        final songs = await db.select(db.songs).get();
        expect(songs.map((s) => s.title), ['Original Song']);
      } finally {
        await validDb.parent.delete(recursive: true);
      }
    });

    test(
        'enforces real decompressed size limits while streaming (ZIP bomb '
        'protection)', () async {
      await seedSong('Original Song', '/music/original.mp3');

      final bigPayload = Uint8List(256 * 1024);
      final archive = Archive()
        ..addFile(ArchiveFile('nexo.sqlite', bigPayload.length, bigPayload));
      final bombZip = writeZipFromArchive(archive, 'bomb.zip');

      final cappedRepo = BackupRepositoryImpl(
        db,
        supportDir.path,
        maxRestoreEntryBytes: 64 * 1024,
        maxRestoreTotalBytes: 64 * 1024,
      );

      final result = await cappedRepo.restoreBackup(bombZip.path);

      expect(result.isErr, isTrue);
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<ValidationFailure>(),
      );
      final songs = await db.select(db.songs).get();
      expect(songs.map((s) => s.title), ['Original Song']);
    });

    test(
        'preserves existing covers on failure and clears stale covers plus '
        'dangling cover_art_path when restoring a DB-only backup', () async {
      final coversDir = Directory(p.join(supportDir.path, 'covers'))
        ..createSync(recursive: true);
      final oldCover = File(p.join(coversDir.path, 'old.jpg'))
        ..writeAsBytesSync([1, 2, 3]);

      final badArchive = Archive()
        ..addFile(ArchiveFile('nexo.sqlite', 3, [1, 2, 3]));
      final badZip = writeZipFromArchive(badArchive, 'bad_with_covers.zip');
      final badResult = await repo.restoreBackup(badZip.path);
      expect(badResult.isErr, isTrue);
      expect(oldCover.existsSync(), isTrue);

      final validDb = await buildValidSqliteFile(
        'nexo.sqlite',
        songTitle: 'Restored Without Covers',
        coverArtPath: '/old/device/covers/missing.jpg',
      );
      try {
        final bytes = validDb.readAsBytesSync();
        final dbOnlyArchive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', bytes.length, bytes));
        final dbOnlyZip = writeZipFromArchive(dbOnlyArchive, 'db_only.zip');

        final okResult = await repo.restoreBackup(dbOnlyZip.path);
        expect(okResult.isOk, isTrue);
        expect(oldCover.existsSync(), isFalse);

        final reopened = AppDatabase(openConnection(dbFile));
        try {
          final restoredSongs = await reopened.select(reopened.songs).get();
          expect(
              restoredSongs.map((s) => s.title), ['Restored Without Covers']);
          expect(restoredSongs.single.coverArtPath, isNull);
          expect(restoredSongs.single.hasNoCover, isFalse);
        } finally {
          await reopened.close();
        }
      } finally {
        await validDb.parent.delete(recursive: true);
      }
    });

    test(
        'preserves cover_art_path when backup includes covers directory and '
        'reports restore progress stages', () async {
      final validDb = await buildValidSqliteFile(
        'nexo.sqlite',
        songTitle: 'Restored With Covers',
        coverArtPath: p.join(supportDir.path, 'covers', 'keep.jpg'),
      );
      try {
        final bytes = validDb.readAsBytesSync();
        final archive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', bytes.length, bytes))
          ..addFile(ArchiveFile('covers/keep.jpg', 3, [9, 8, 7]));
        final zip = writeZipFromArchive(archive, 'with_covers.zip');

        final events = <BackupProgress>[];
        final result = await repo.restoreBackup(
          zip.path,
          onProgress: events.add,
        );
        expect(result.isOk, isTrue);
        expect(
          File(p.join(supportDir.path, 'covers', 'keep.jpg')).existsSync(),
          isTrue,
        );

        expect(
          events.map((e) => e.stage).toSet(),
          containsAll(const [
            BackupStage.readingArchive,
            BackupStage.extracting,
            BackupStage.validatingDatabase,
            BackupStage.applyingBackup,
          ]),
        );
        final lastExtract =
            events.lastWhere((e) => e.stage == BackupStage.extracting);
        expect(lastExtract.completed, lastExtract.total);
        expect(lastExtract.total, greaterThanOrEqualTo(2));

        final reopened = AppDatabase(openConnection(dbFile));
        try {
          final restoredSongs = await reopened.select(reopened.songs).get();
          expect(
            restoredSongs.single.coverArtPath,
            p.join(supportDir.path, 'covers', 'keep.jpg'),
          );
        } finally {
          await reopened.close();
        }
      } finally {
        await validDb.parent.delete(recursive: true);
      }
    });

    test(
        'removes residual -wal and -shm files present before restore so '
        'reopening reads restored DB cleanly', () async {
      await seedSong('Original Song', '/music/original.mp3');

      final validDb = await buildValidSqliteFile(
        'nexo.sqlite',
        songTitle: 'Clean Restored Song',
      );
      try {
        final bytes = validDb.readAsBytesSync();
        final archive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', bytes.length, bytes));
        final zip = writeZipFromArchive(archive, 'clean_restore.zip');

        await db.close();
        final walFile = File(p.join(supportDir.path, 'nexo.sqlite-wal'))
          ..writeAsBytesSync([0xDE, 0xAD, 0xBE, 0xEF]);
        final shmFile = File(p.join(supportDir.path, 'nexo.sqlite-shm'))
          ..writeAsBytesSync([0xCA, 0xFE, 0xBA, 0xBE]);

        final result = await repo.restoreBackup(zip.path);
        expect(result.isOk, isTrue);
        expect(walFile.existsSync(), isFalse);
        expect(shmFile.existsSync(), isFalse);

        final reopened = AppDatabase(openConnection(dbFile));
        try {
          final songs = await reopened.select(reopened.songs).get();
          expect(songs.map((s) => s.title), ['Clean Restored Song']);
        } finally {
          await reopened.close();
        }
      } finally {
        await validDb.parent.delete(recursive: true);
      }
    });

    test(
        'resets v17/t9 one-shot markers when restoring a schema < 17 backup '
        'and Drift migrates cleanly on reopen', () async {
      final legacyDb = await buildValidSqliteFile(
        'nexo.sqlite',
        songTitle: 'Legacy v16 Song',
        userVersion: 16,
      );
      try {
        final bytes = legacyDb.readAsBytesSync();
        final archive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', bytes.length, bytes));
        final zip = writeZipFromArchive(archive, 'legacy_v16.zip');

        final v17Marker =
            File(p.join(supportDir.path, 'cover_cache.v17.purged'))
              ..writeAsStringSync('done');
        final t9Marker =
            File(p.join(supportDir.path, 'metadata_recovery.t9.done'))
              ..writeAsStringSync('done');

        final result = await repo.restoreBackup(zip.path);
        expect(result.isOk, isTrue);
        expect(v17Marker.existsSync(), isFalse);
        expect(t9Marker.existsSync(), isFalse);

        final reopened = AppDatabase(openConnection(dbFile));
        try {
          final songs = await reopened.select(reopened.songs).get();
          expect(songs.map((s) => s.title), ['Legacy v16 Song']);
          final ver =
              await reopened.customSelect('PRAGMA user_version;').getSingle();
          expect(ver.data['user_version'], 27);
        } finally {
          await reopened.close();
        }
      } finally {
        await legacyDb.parent.delete(recursive: true);
      }
    });

    test(
        'Phase 2 rollback: restores previous DB and covers on disk when commit '
        'fails after _db.close()', () async {
      await seedSong('Original Song', '/music/original.mp3');
      await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');
      final coversDir = Directory(p.join(supportDir.path, 'covers'))
        ..createSync(recursive: true);
      final oldCover = File(p.join(coversDir.path, 'old.jpg'))
        ..writeAsBytesSync([7, 7, 7]);

      final validDb = await buildValidSqliteFile(
        'nexo.sqlite',
        songTitle: 'New Song Never Committed',
      );
      try {
        final dbBytes = validDb.readAsBytesSync();
        final archive = Archive()
          ..addFile(ArchiveFile('nexo.sqlite', dbBytes.length, dbBytes))
          ..addFile(ArchiveFile('covers/new.jpg', 3, [4, 5, 6]));
        final zip = writeZipFromArchive(archive, 'rollback_test.zip');

        final failingRepo = BackupRepositoryImpl(
          db,
          supportDir.path,
          onBeforeCommitDbForTest: () async {
            throw const FileSystemException('Simulated I/O failure on rename');
          },
        );

        final result = await failingRepo.restoreBackup(zip.path);

        expect(result.isErr, isTrue);
        final failure = result.when(ok: (_) => null, err: (e) => e);
        expect(failure, isA<BackupRestoreFailure>());
        expect((failure as BackupRestoreFailure).requiresRestart, isTrue);

        expect(oldCover.existsSync(), isTrue);
        expect(
          File(p.join(coversDir.path, 'new.jpg')).existsSync(),
          isFalse,
        );

        final reopened = AppDatabase(openConnection(dbFile));
        try {
          final songs = await reopened.select(reopened.songs).get();
          expect(songs.map((s) => s.title), ['Original Song']);
        } finally {
          await reopened.close();
        }
      } finally {
        await validDb.parent.delete(recursive: true);
      }
    });
  });
}

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../../domain/repositories/backup_repository.dart';
import '../local/app_database.dart';

const int _defaultMaxRestoreEntries = 50000;
const int _defaultMaxRestoreEntryBytes = 512 * 1024 * 1024; // 512 MB
const int _defaultMaxRestoreTotalBytes = 2 * 1024 * 1024 * 1024; // 2 GB
const int _defaultMaxRestoreZipBytes = 2 * 1024 * 1024 * 1024; // 2 GB
const int _extractBufferBytes = 64 * 1024; // 64 KB

final class _CountingOutputStream extends OutputStreamBase {
  _CountingOutputStream({
    required OutputFileStream inner,
    required int maxEntryBytes,
    required int maxTotalBytes,
    required int initialTotalBytes,
  })  : _inner = inner,
        _maxEntryBytes = maxEntryBytes,
        _maxTotalBytes = maxTotalBytes,
        _totalBytes = initialTotalBytes;

  final OutputFileStream _inner;
  final int _maxEntryBytes;
  final int _maxTotalBytes;
  int _entryBytes = 0;
  int _totalBytes;

  int get totalBytesWritten => _totalBytes;

  void _consume(int count) {
    if (count < 0) {
      throw const FormatException('Invalid negative write size.');
    }
    if (_entryBytes + count > _maxEntryBytes ||
        _totalBytes + count > _maxTotalBytes) {
      throw const FormatException(
        'Backup exceeds maximum allowed decompressed size.',
      );
    }
    _entryBytes += count;
    _totalBytes += count;
  }

  @override
  int get length => _inner.length;

  @override
  void flush() => _inner.flush();

  @override
  void writeByte(int value) {
    _consume(1);
    _inner.writeByte(value);
  }

  @override
  void writeBytes(List<int> bytes, [int? len]) {
    final count = len ?? bytes.length;
    _consume(count);
    _inner.writeBytes(bytes, len);
  }

  @override
  void writeInputStream(InputStreamBase stream) {
    if (stream is InputStream) {
      _consume(stream.length);
      _inner.writeInputStream(stream);
      return;
    }

    var remaining = stream.length;
    const chunkSize = _extractBufferBytes;
    while (remaining > 0) {
      final toRead = remaining > chunkSize ? chunkSize : remaining;
      _consume(toRead);
      final chunk = stream.readBytes(toRead).toUint8List();
      _inner.writeBytes(chunk, chunk.length);
      remaining -= toRead;
    }
  }

  @override
  void writeUint16(int value) {
    _consume(2);
    _inner.writeUint16(value);
  }

  @override
  void writeUint32(int value) {
    _consume(4);
    _inner.writeUint32(value);
  }

  @override
  void writeUint64(int value) {
    _consume(8);
    _inner.writeUint64(value);
  }
}

String? _normalizeAllowedArchiveEntry(String rawName) {
  if (rawName.isEmpty ||
      rawName.contains('\x00') ||
      rawName.contains('\\') ||
      rawName.startsWith('/') ||
      RegExp(r'^[a-zA-Z]:').hasMatch(rawName)) {
    return null;
  }

  final trimmed =
      rawName.endsWith('/') ? rawName.substring(0, rawName.length - 1) : rawName;
  if (trimmed.isEmpty) {
    return null;
  }

  final segments = trimmed.split('/');
  if (segments.any((s) => s.isEmpty || s == '.' || s == '..')) {
    return null;
  }

  if (segments.length == 1 && segments[0] == 'nexo.sqlite') {
    return 'nexo.sqlite';
  }

  if (segments.length == 2 && segments[0] == 'covers') {
    return 'covers/${segments[1]}';
  }

  return null;
}

class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(
    this._db,
    this._baseDir, {
    int maxRestoreEntries = _defaultMaxRestoreEntries,
    int maxRestoreEntryBytes = _defaultMaxRestoreEntryBytes,
    int maxRestoreTotalBytes = _defaultMaxRestoreTotalBytes,
    int maxRestoreZipBytes = _defaultMaxRestoreZipBytes,
    Future<void> Function()? onBeforeCommitDbForTest,
  })  : _maxRestoreEntries = maxRestoreEntries,
        _maxRestoreEntryBytes = maxRestoreEntryBytes,
        _maxRestoreTotalBytes = maxRestoreTotalBytes,
        _maxRestoreZipBytes = maxRestoreZipBytes,
        _onBeforeCommitDbForTest = onBeforeCommitDbForTest;

  final AppDatabase _db;
  final String _baseDir;
  final int _maxRestoreEntries;
  final int _maxRestoreEntryBytes;
  final int _maxRestoreTotalBytes;
  final int _maxRestoreZipBytes;
  final Future<void> Function()? _onBeforeCommitDbForTest;

  @override
  Future<Result<String, Failure>> createBackup({
    bool includeCovers = false,
    String? destinationDirectory,
  }) async {
    final dbFile = File(p.join(_baseDir, 'nexo.sqlite'));
    if (!await dbFile.exists()) {
      return const Err(
        ValidationFailure('Cannot create backup: database file not found.'),
      );
    }

    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;

    final backupDir = destinationDirectory != null
        ? Directory(destinationDirectory)
        : Directory(_baseDir);

    final tempBackupDir = Directory(p.join(_baseDir, 'temp_backup'));

    try {
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      if (await tempBackupDir.exists()) {
        await tempBackupDir.delete(recursive: true);
      }
      await tempBackupDir.create(recursive: true);

      final tempSnapshotPath = p.join(tempBackupDir.path, 'nexo.sqlite');
      // VACUUM INTO writes a transactionally consistent, WAL-free SQLite
      // snapshot incorporating all committed WAL frames.
      await _db.customStatement('VACUUM INTO ?', [tempSnapshotPath]);

      final snapshotFile = File(tempSnapshotPath);
      if (!await snapshotFile.exists() || await snapshotFile.length() == 0) {
        return const Err(
          UnexpectedFailure('Backup snapshot failed: empty database image.'),
        );
      }

      final zipPath = p.join(backupDir.path, 'nexo_backup_$timestamp.zip');
      final coversPath = p.join(_baseDir, 'covers');

      final errorMessage = await Isolate.run(() async {
        try {
          final encoder = ZipFileEncoder();
          encoder.create(zipPath);

          await encoder.addFile(File(tempSnapshotPath), 'nexo.sqlite');

          if (includeCovers) {
            final coversDir = Directory(coversPath);
            if (coversDir.existsSync()) {
              for (final entity in coversDir.listSync(followLinks: false)) {
                if (entity is File) {
                  await encoder.addFile(
                    entity,
                    'covers/${p.basename(entity.path)}',
                  );
                }
              }
            }
          }

          await encoder.close();
          return null;
        } catch (e) {
          try {
            final partialZip = File(zipPath);
            if (partialZip.existsSync()) {
              partialZip.deleteSync();
            }
          } catch (_) {}
          return e.toString();
        }
      });

      if (errorMessage != null) {
        return Err(UnexpectedFailure('Backup failed: $errorMessage'));
      }

      return Ok(zipPath);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to create backup: $e', cause: e));
    } finally {
      try {
        if (await tempBackupDir.exists()) {
          await tempBackupDir.delete(recursive: true);
        }
      } catch (_) {}
    }
  }

  @override
  Future<Result<void, Failure>> restoreBackup(String zipPath) async {
    final zipFile = File(zipPath);
    if (!await zipFile.exists()) {
      return const Err(ValidationFailure('Backup file does not exist.'));
    }

    final int zipLength;
    try {
      zipLength = await zipFile.length();
    } catch (e) {
      return Err(ValidationFailure('Could not read backup file: $e'));
    }

    if (zipLength == 0 || zipLength > _maxRestoreZipBytes) {
      return const Err(
        ValidationFailure('Backup file size is invalid or exceeds limit.'),
      );
    }

    final tempDir = Directory(p.join(_baseDir, 'temp_restore'));
    final rollbackDir = Directory(p.join(_baseDir, 'restore_rollback'));
    final targetCovers = Directory(p.join(_baseDir, 'covers'));
    final rollbackCoversDir = Directory(p.join(rollbackDir.path, 'covers'));
    var coversStaged = false;

    Future<void> cleanupTempDirs() async {
      for (final dir in [tempDir, rollbackDir]) {
        try {
          if (await dir.exists()) {
            await dir.delete(recursive: true);
          }
        } catch (_) {}
      }
    }

    Future<void> restoreRollbackCovers() async {
      if (!coversStaged) {
        return;
      }
      try {
        if (await targetCovers.exists()) {
          await targetCovers.delete(recursive: true);
        }
      } catch (_) {}
      try {
        if (await rollbackCoversDir.exists()) {
          await rollbackCoversDir.rename(targetCovers.path);
        }
      } catch (_) {}
    }

    try {
      await cleanupTempDirs();
      await tempDir.create(recursive: true);
      await rollbackDir.create(recursive: true);

      final maxEntries = _maxRestoreEntries;
      final maxEntryBytes = _maxRestoreEntryBytes;
      final maxTotalBytes = _maxRestoreTotalBytes;
      final tempDirPath = tempDir.path;

      // Phase 1A: Safe streaming extraction in background isolate.
      final extractError = await Isolate.run(() async {
        InputFileStream? input;
        Archive? archive;
        try {
          input = InputFileStream(zipPath);
          archive = ZipDecoder().decodeBuffer(input);

          final canonicalTempDir =
              Directory(tempDirPath).resolveSymbolicLinksSync();
          var entryCount = 0;
          var totalExtractedBytes = 0;
          var seenDb = false;

          for (final file in archive.files) {
            entryCount++;
            if (entryCount > maxEntries) {
              throw FormatException(
                'Backup exceeds maximum allowed file count ($maxEntries).',
              );
            }

            if (file.isSymbolicLink) {
              throw FormatException(
                'Backup contains disallowed symbolic link: ${file.name}',
              );
            }

            final rawName = file.name;
            if (!file.isFile) {
              final dirTrimmed = rawName.endsWith('/')
                  ? rawName.substring(0, rawName.length - 1)
                  : rawName;
              if (dirTrimmed == 'covers') {
                Directory(p.join(canonicalTempDir, 'covers'))
                    .createSync(recursive: true);
                continue;
              }
              throw FormatException(
                'Backup contains disallowed directory entry: $rawName',
              );
            }

            final allowedPath = _normalizeAllowedArchiveEntry(rawName);
            if (allowedPath == null) {
              throw FormatException(
                'Backup contains disallowed entry: $rawName',
              );
            }

            if (allowedPath == 'nexo.sqlite') {
              if (seenDb) {
                throw const FormatException(
                  'Backup contains duplicate nexo.sqlite entries.',
                );
              }
              seenDb = true;
            }

            final targetPath = p.normalize(p.join(canonicalTempDir, allowedPath));
            if (!p.isWithin(canonicalTempDir, targetPath)) {
              throw FormatException(
                'Archive entry escapes staging directory: $rawName',
              );
            }

            final outFile = File(targetPath);
            outFile.parent.createSync(recursive: true);

            final output = OutputFileStream(
              outFile.path,
              bufferSize: _extractBufferBytes,
            );
            final counting = _CountingOutputStream(
              inner: output,
              maxEntryBytes: maxEntryBytes,
              maxTotalBytes: maxTotalBytes,
              initialTotalBytes: totalExtractedBytes,
            );
            try {
              file.writeContent(counting);
            } finally {
              await output.close();
            }
            totalExtractedBytes = counting.totalBytesWritten;
          }

          return null;
        } catch (e) {
          return e.toString();
        } finally {
          if (archive != null) {
            try {
              await archive.clear();
            } catch (_) {}
          }
          if (input != null) {
            try {
              await input.close();
            } catch (_) {}
          }
        }
      });

      if (extractError != null) {
        await cleanupTempDirs();
        return Err(ValidationFailure('Failed to extract backup: $extractError'));
      }

      final extractedDb = File(p.join(tempDir.path, 'nexo.sqlite'));
      if (!await extractedDb.exists()) {
        await cleanupTempDirs();
        return const Err(
          ValidationFailure('Invalid backup file: nexo.sqlite not found.'),
        );
      }

      // Phase 1B: Validate SQLite integrity, schema compatibility, and tables
      // before modifying covers or closing the live AppDatabase.
      final int restoredUserVersion;
      try {
        restoredUserVersion = _validateExtractedDatabase(
          extractedDb.path,
          _db.schemaVersion,
        );
      } catch (e) {
        await cleanupTempDirs();
        return Err(
          ValidationFailure('Invalid backup database: $e'),
        );
      }

      // Clear dangling cover_art_path references on the staged DB when restoring
      // a DB-only archive so UI renders clean placeholders instead of missing-file
      // errors and Force Library Rescan / cover extraction can repopulate them.
      final extractedCovers = Directory(p.join(tempDir.path, 'covers'));
      if (!await extractedCovers.exists()) {
        try {
          _clearMissingCoverPathsOnStagedDb(
            extractedDb.path,
            restoredUserVersion,
          );
        } catch (e) {
          await cleanupTempDirs();
          return Err(
            ValidationFailure(
              'Failed to prepare restored database without covers: $e',
            ),
          );
        }
      }

      // Phase 1C: Stage covers swap with rollback BEFORE closing _db.
      try {
        if (await targetCovers.exists()) {
          await targetCovers.rename(rollbackCoversDir.path);
          coversStaged = true;
        }
        if (await extractedCovers.exists()) {
          coversStaged = true;
          await extractedCovers.rename(targetCovers.path);
        }
      } catch (e) {
        await restoreRollbackCovers();
        await cleanupTempDirs();
        return Err(
          BackupRestoreFailure(
            'Failed to stage cover art cache; current library was preserved.',
            requiresRestart: false,
            cause: e,
          ),
        );
      }

      // Phase 2: Close DB, clean residual WAL/SHM, commit nexo.sqlite atomically,
      // and reconcile one-shot startup markers if restoring an older schema.
      final targetDb = File(p.join(_baseDir, 'nexo.sqlite'));
      final rollbackDb = File(p.join(rollbackDir.path, 'nexo.sqlite'));

      await _db.close();

      try {
        if (await targetDb.exists()) {
          await targetDb.rename(rollbackDb.path);
        }

        await _deleteResidualWalFiles();

        if (_onBeforeCommitDbForTest != null) {
          await _onBeforeCommitDbForTest();
        }

        await extractedDb.rename(targetDb.path);

        if (restoredUserVersion < 17) {
          await _resetLegacyMarkers();
        }
      } catch (e) {
        try {
          if (await targetDb.exists()) {
            await targetDb.delete();
          }
          await _deleteResidualWalFiles();
          if (await rollbackDb.exists()) {
            await rollbackDb.rename(targetDb.path);
          }
        } catch (_) {}
        await restoreRollbackCovers();
        await cleanupTempDirs();
        return Err(
          BackupRestoreFailure(
            'Failed while replacing database. Previous data was restored on '
            'disk; please restart Nexo.',
            requiresRestart: true,
            cause: e,
          ),
        );
      }

      await cleanupTempDirs();
      return const Ok(null);
    } catch (e) {
      await restoreRollbackCovers();
      await cleanupTempDirs();
      return Err(
        BackupRestoreFailure(
          'Failed to restore backup: $e',
          requiresRestart: false,
          cause: e,
        ),
      );
    }
  }

  int _validateExtractedDatabase(String dbPath, int maxSchemaVersion) {
    final ro = sqlite.sqlite3.open(dbPath, mode: sqlite.OpenMode.readOnly);
    try {
      final integrityRows = ro.select('PRAGMA integrity_check;');
      if (integrityRows.isEmpty ||
          integrityRows.first['integrity_check'] != 'ok') {
        throw const FormatException('SQLite integrity check failed.');
      }

      final versionRows = ro.select('PRAGMA user_version;');
      final userVersion = versionRows.first['user_version'] as int;
      if (userVersion <= 0 || userVersion > maxSchemaVersion) {
        throw FormatException(
          'Incompatible backup schema version: $userVersion '
          '(max supported: $maxSchemaVersion).',
        );
      }

      final tableRows = ro.select(
        "SELECT name FROM sqlite_master WHERE type = 'table';",
      );
      final existingTables =
          tableRows.map((r) => r['name'] as String).toSet();

      final requiredTables = <String>{
        'songs',
        'playback_queues',
        'queue_songs',
        'playback_settings_table',
        'active_session_table',
        if (userVersion >= 2) ...['playlists', 'playlist_songs'],
        if (userVersion >= 3) ...['playback_history', 'item_interactions'],
        if (userVersion >= 5) 'app_preferences_table',
        if (userVersion >= 6) ...['indexed_folders', 'excluded_folders'],
      };

      final missing = requiredTables.difference(existingTables);
      if (missing.isNotEmpty) {
        throw FormatException(
          'Missing required tables: ${missing.join(', ')}.',
        );
      }

      return userVersion;
    } finally {
      ro.close();
    }
  }

  void _clearMissingCoverPathsOnStagedDb(
    String dbPath,
    int userVersion,
  ) {
    final rw = sqlite.sqlite3.open(dbPath);
    try {
      if (userVersion >= 11) {
        rw.execute(
          'UPDATE songs SET cover_art_path = NULL, has_no_cover = 0 '
          'WHERE cover_art_path IS NOT NULL;',
        );
      } else {
        rw.execute(
          'UPDATE songs SET cover_art_path = NULL '
          'WHERE cover_art_path IS NOT NULL;',
        );
      }
    } finally {
      rw.close();
    }
  }

  Future<void> _deleteResidualWalFiles() async {
    for (final suffix in const ['-wal', '-shm']) {
      final walFile = File(p.join(_baseDir, 'nexo.sqlite$suffix'));
      if (await walFile.exists()) {
        await walFile.delete();
      }
    }
  }

  Future<void> _resetLegacyMarkers() async {
    for (final markerName in const [
      'cover_cache.v17.purged',
      'metadata_recovery.t9.done',
    ]) {
      final marker = File(p.join(_baseDir, markerName));
      if (await marker.exists()) {
        await marker.delete();
      }
    }
  }
}

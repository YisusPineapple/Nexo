import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/backup_progress.dart';
import '../../domain/repositories/backup_repository.dart';
import '../local/app_database.dart';

const int _defaultMaxRestoreEntries = 50000;
const int _defaultMaxRestoreEntryBytes = 512 * 1024 * 1024; // 512 MB
const int _defaultMaxRestoreTotalBytes = 2 * 1024 * 1024 * 1024; // 2 GB
const int _defaultMaxRestoreZipBytes = 2 * 1024 * 1024 * 1024; // 2 GB
const int _extractBufferBytes = 64 * 1024; // 64 KB
const int _progressThrottleMs = 80;
const int _yieldEveryItems = 50;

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

  final trimmed = rawName.endsWith('/')
      ? rawName.substring(0, rawName.length - 1)
      : rawName;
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

void _sendProgress(
  SendPort sendPort,
  BackupStage stage,
  int completed,
  int total,
) {
  sendPort.send(<String, Object>{
    'type': 'progress',
    'stage': stage.index,
    'completed': completed,
    'total': total,
  });
}

void _dispatchProgress(
  Map<Object?, Object?> message,
  BackupProgressCallback? onProgress,
) {
  if (onProgress == null) {
    return;
  }
  final stageIndex = message['stage'];
  final completed = message['completed'];
  final total = message['total'];
  if (stageIndex is int &&
      stageIndex >= 0 &&
      stageIndex < BackupStage.values.length &&
      completed is int &&
      total is int) {
    onProgress(
      BackupProgress(
        stage: BackupStage.values[stageIndex],
        completed: completed,
        total: total,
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
    final existingTables = tableRows.map((r) => r['name'] as String).toSet();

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

Future<Map<String, Object?>> _runWorkerIsolate(
  void Function(Map<String, Object?> args) entryPoint,
  Map<String, Object?> args, {
  BackupProgressCallback? onProgress,
}) async {
  final receivePort = ReceivePort();
  final errorPort = ReceivePort();
  final exitPort = ReceivePort();
  final completer = Completer<Map<String, Object?>>();
  Timer? exitFallbackTimer;

  late final StreamSubscription<Object?> messageSub;
  late final StreamSubscription<Object?> errorSub;
  late final StreamSubscription<Object?> exitSub;

  void finish(Map<String, Object?> result) {
    if (!completer.isCompleted) {
      completer.complete(result);
    }
  }

  messageSub = receivePort.listen((Object? message) {
    if (message is Map<Object?, Object?>) {
      final type = message['type'];
      if (type == 'progress') {
        _dispatchProgress(message, onProgress);
        return;
      }
      if (type == 'done') {
        finish(
          message.map(
            (key, value) => MapEntry(key.toString(), value),
          ),
        );
      }
    }
  });

  errorSub = errorPort.listen((Object? errorMessage) {
    final errorText = errorMessage is List && errorMessage.isNotEmpty
        ? errorMessage.first.toString()
        : errorMessage.toString();
    finish(<String, Object?>{
      'type': 'done',
      'errorKind': 'isolate',
      'error': errorText,
    });
  });

  exitSub = exitPort.listen((Object? _) {
    exitFallbackTimer?.cancel();
    exitFallbackTimer = Timer(const Duration(milliseconds: 50), () {
      finish(<String, Object?>{
        'type': 'done',
        'errorKind': 'isolate',
        'error': 'Background isolate exited unexpectedly.',
      });
    });
  });

  try {
    final payload = Map<String, Object?>.of(args)
      ..['sendPort'] = receivePort.sendPort;
    await Isolate.spawn<Map<String, Object?>>(
      entryPoint,
      payload,
      onError: errorPort.sendPort,
      onExit: exitPort.sendPort,
    );
    return await completer.future;
  } catch (e) {
    return <String, Object?>{
      'type': 'done',
      'errorKind': 'isolate',
      'error': e.toString(),
    };
  } finally {
    exitFallbackTimer?.cancel();
    await messageSub.cancel();
    await errorSub.cancel();
    await exitSub.cancel();
    receivePort.close();
    errorPort.close();
    exitPort.close();
  }
}

Future<void> _createBackupWorker(Map<String, Object?> args) async {
  final sendPort = args['sendPort']! as SendPort;
  final zipPath = args['zipPath']! as String;
  final snapshotPath = args['snapshotPath']! as String;
  final coversPath = args['coversPath']! as String;
  final includeCovers = args['includeCovers']! as bool;

  try {
    final coverFiles = <File>[];
    if (includeCovers) {
      final coversDir = Directory(coversPath);
      if (coversDir.existsSync()) {
        for (final entity in coversDir.listSync(followLinks: false)) {
          if (entity is File) {
            coverFiles.add(entity);
          }
        }
      }
    }

    final totalItems = 1 + coverFiles.length;
    _sendProgress(sendPort, BackupStage.archiving, 0, totalItems);

    final encoder = ZipFileEncoder();
    encoder.create(zipPath);

    await encoder.addFile(
      File(snapshotPath),
      'nexo.sqlite',
      ZipFileEncoder.GZIP,
    );

    var completed = 1;
    _sendProgress(sendPort, BackupStage.archiving, completed, totalItems);

    final stopwatch = Stopwatch()..start();
    for (var i = 0; i < coverFiles.length; i++) {
      final entity = coverFiles[i];
      // Verified in archive 3.6.1 zip_encoder.dart: STORE skips Deflate and
      // streams CRC32 in 1 MB chunks instead of loading entire cover files
      // into RAM with toUint8List().
      await encoder.addFile(
        entity,
        'covers/${p.basename(entity.path)}',
        ZipFileEncoder.STORE,
      );
      completed++;
      if (completed == totalItems ||
          stopwatch.elapsedMilliseconds >= _progressThrottleMs) {
        _sendProgress(sendPort, BackupStage.archiving, completed, totalItems);
        stopwatch.reset();
      }
      if ((i + 1) % _yieldEveryItems == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }

    _sendProgress(
      sendPort,
      BackupStage.finalizingArchive,
      totalItems,
      totalItems,
    );
    await encoder.close();

    sendPort.send(<String, Object?>{
      'type': 'done',
      'error': null,
    });
  } catch (e) {
    try {
      final partialZip = File(zipPath);
      if (partialZip.existsSync()) {
        partialZip.deleteSync();
      }
    } catch (_) {}
    sendPort.send(<String, Object?>{
      'type': 'done',
      'error': e.toString(),
    });
  }
}

Future<void> _restoreBackupWorker(Map<String, Object?> args) async {
  final sendPort = args['sendPort']! as SendPort;
  final zipPath = args['zipPath']! as String;
  final tempDirPath = args['tempDirPath']! as String;
  final maxEntries = args['maxEntries']! as int;
  final maxEntryBytes = args['maxEntryBytes']! as int;
  final maxTotalBytes = args['maxTotalBytes']! as int;
  final maxSchemaVersion = args['maxSchemaVersion']! as int;

  // Phase 1A: Safe streaming extraction in background isolate.
  InputFileStream? input;
  Archive? archive;
  try {
    _sendProgress(sendPort, BackupStage.readingArchive, 0, 0);
    input = InputFileStream(zipPath);
    archive = ZipDecoder().decodeBuffer(input);

    final canonicalTempDir = Directory(tempDirPath).resolveSymbolicLinksSync();
    final totalEntries = archive.files.length;
    _sendProgress(sendPort, BackupStage.extracting, 0, totalEntries);

    final stopwatch = Stopwatch()..start();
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
          if (entryCount == totalEntries ||
              stopwatch.elapsedMilliseconds >= _progressThrottleMs) {
            _sendProgress(
              sendPort,
              BackupStage.extracting,
              entryCount,
              totalEntries,
            );
            stopwatch.reset();
          }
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

      if (entryCount == totalEntries ||
          stopwatch.elapsedMilliseconds >= _progressThrottleMs) {
        _sendProgress(
          sendPort,
          BackupStage.extracting,
          entryCount,
          totalEntries,
        );
        stopwatch.reset();
      }
      if (entryCount % _yieldEveryItems == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }

    _sendProgress(sendPort, BackupStage.extracting, totalEntries, totalEntries);
  } catch (e) {
    sendPort.send(<String, Object?>{
      'type': 'done',
      'errorKind': 'extract',
      'error': e.toString(),
    });
    return;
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

  final extractedDb = File(p.join(tempDirPath, 'nexo.sqlite'));
  if (!extractedDb.existsSync()) {
    sendPort.send(<String, Object?>{
      'type': 'done',
      'errorKind': 'missingDb',
      'error': null,
    });
    return;
  }

  // Phase 1B: Validate SQLite integrity, schema compatibility, and tables off
  // the main isolate before modifying covers or closing the live AppDatabase.
  _sendProgress(sendPort, BackupStage.validatingDatabase, 0, 0);

  final int restoredUserVersion;
  try {
    restoredUserVersion = _validateExtractedDatabase(
      extractedDb.path,
      maxSchemaVersion,
    );
  } catch (e) {
    sendPort.send(<String, Object?>{
      'type': 'done',
      'errorKind': 'validate',
      'error': e.toString(),
    });
    return;
  }

  // Clear dangling cover_art_path references on the staged DB when restoring
  // a DB-only archive so UI renders clean placeholders instead of missing-file
  // errors and Force Library Rescan / cover extraction can repopulate them.
  final extractedCovers = Directory(p.join(tempDirPath, 'covers'));
  if (!extractedCovers.existsSync()) {
    try {
      _clearMissingCoverPathsOnStagedDb(
        extractedDb.path,
        restoredUserVersion,
      );
    } catch (e) {
      sendPort.send(<String, Object?>{
        'type': 'done',
        'errorKind': 'clearCovers',
        'error': e.toString(),
      });
      return;
    }
  }

  sendPort.send(<String, Object?>{
    'type': 'done',
    'errorKind': null,
    'error': null,
    'userVersion': restoredUserVersion,
  });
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
    BackupProgressCallback? onProgress,
  }) async {
    final dbFile = File(p.join(_baseDir, 'nexo.sqlite'));
    if (!await dbFile.exists()) {
      return const Err(
        ValidationFailure('Cannot create backup: database file not found.'),
      );
    }

    final timestamp =
        DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;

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

      onProgress?.call(
        const BackupProgress(stage: BackupStage.preparingSnapshot),
      );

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

      final workerResult = await _runWorkerIsolate(
        _createBackupWorker,
        <String, Object?>{
          'zipPath': zipPath,
          'snapshotPath': tempSnapshotPath,
          'coversPath': coversPath,
          'includeCovers': includeCovers,
        },
        onProgress: onProgress,
      );

      final errorMessage = workerResult['error'] as String?;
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
  Future<Result<void, Failure>> restoreBackup(
    String zipPath, {
    BackupProgressCallback? onProgress,
  }) async {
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

      // Phase 1A + 1B: Stream extraction, SQLite integrity/schema validation,
      // and DB-only cover_art_path cleanup inside one background isolate.
      final workerResult = await _runWorkerIsolate(
        _restoreBackupWorker,
        <String, Object?>{
          'zipPath': zipPath,
          'tempDirPath': tempDir.path,
          'maxEntries': _maxRestoreEntries,
          'maxEntryBytes': _maxRestoreEntryBytes,
          'maxTotalBytes': _maxRestoreTotalBytes,
          'maxSchemaVersion': _db.schemaVersion,
        },
        onProgress: onProgress,
      );

      final errorKind = workerResult['errorKind'] as String?;
      final errorMessage = workerResult['error'] as String?;
      if (errorKind != null) {
        await cleanupTempDirs();
        switch (errorKind) {
          case 'missingDb':
            return const Err(
              ValidationFailure('Invalid backup file: nexo.sqlite not found.'),
            );
          case 'validate':
            return Err(
              ValidationFailure('Invalid backup database: $errorMessage'),
            );
          case 'clearCovers':
            return Err(
              ValidationFailure(
                'Failed to prepare restored database without covers: '
                '$errorMessage',
              ),
            );
          default:
            return Err(
              ValidationFailure('Failed to extract backup: $errorMessage'),
            );
        }
      }

      final restoredUserVersion = workerResult['userVersion'] as int;
      final extractedDb = File(p.join(tempDir.path, 'nexo.sqlite'));
      final extractedCovers = Directory(p.join(tempDir.path, 'covers'));

      onProgress?.call(
        const BackupProgress(stage: BackupStage.applyingBackup),
      );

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

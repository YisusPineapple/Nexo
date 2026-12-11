import 'dart:io';

import 'package:drift/native.dart' show NativeDatabase;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:nexo/core/utils/crash_logger.dart';
import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/song_repository_impl.dart';
import 'package:nexo/domain/entities/audio_format.dart';

import '../../domain/repositories/fakes/fake_library_folder_repository.dart';

void main() {
  late Directory logDir;
  late Directory tempDir;
  late String cacheDir;
  late AppDatabase db;
  late SongRepositoryImpl repo;

  setUpAll(() async {
    logDir = await Directory.systemTemp.createTemp('nexo_rg_skip_log_');
    final prevFlutterError = FlutterError.onError;
    final prevPlatformError = PlatformDispatcher.instance.onError;
    CrashLogger.init(logDir.path);
    FlutterError.onError = prevFlutterError;
    PlatformDispatcher.instance.onError = prevPlatformError;
  });

  tearDownAll(() async {
    if (await logDir.exists()) {
      await logDir.delete(recursive: true);
    }
  });

  setUp(() async {
    await CrashLogger.clearLog();
    final rawTempDir =
        await Directory.systemTemp.createTemp('nexo_cover_rg_skip_');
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
      'cover extraction pass skips amr.readAllMetadata while extracting '
      'embedded cover art', () async {
    final fixturePath = p.normalize(
      File('test/fixtures/t9_amr/10_with_cover.flac')
          .resolveSymbolicLinksSync(),
    );
    expect(File(fixturePath).existsSync(), isTrue);

    await db.into(db.songs).insert(
          SongsCompanion.insert(
            title: '10_with_cover',
            trackArtistId: 'T9 Fixture Artist',
            durationMs: 2000,
            filePath: fixturePath,
            format: AudioFormat.flac,
            fileSizeBytes: File(fixturePath).lengthSync(),
            genreNames: const [],
            dateAddedUtcMs: 0,
          ),
        );

    await repo.startBackgroundCoverExtractionForTest();

    final logContent = await CrashLogger.readLog();
    final rgLines = logContent
        .split('\n')
        .where(
            (line) => line.contains('pasada=covers fase=amr.readAllMetadata'))
        .toList();

    expect(rgLines, hasLength(1));
    expect(
      rgLines.single,
      contains('llamadas=0'),
      reason: 'Cover extraction pass must not re-run amr.readAllMetadata '
          'for ReplayGain tags.',
    );

    final row = await (db.select(db.songs)
          ..where((t) => t.filePath.equals(fixturePath)))
        .getSingle();
    expect(row.coverArtPath, isNotNull);
    expect(File(row.coverArtPath!).existsSync(), isTrue);
    expect(row.hasNoCover, isFalse);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('scan pass still reads ReplayGain tags for FLAC files', () async {
    final musicDir = Directory(p.join(tempDir.path, 'music'));
    await musicDir.create(recursive: true);
    final source = File('test/fixtures/t9_amr/01_flac_replaygain.flac');
    expect(source.existsSync(), isTrue);

    final target = File(p.join(musicDir.path, 'track.flac'));
    await source.copy(target.path);
    final canonicalPath = p.normalize(target.resolveSymbolicLinksSync());

    final result = await repo.indexDirectories([musicDir.path]);
    expect(result.isOk, isTrue);

    final row = await (db.select(db.songs)
          ..where((t) => t.filePath.equals(canonicalPath)))
        .getSingle();
    expect(row.replayGainTrackDb, closeTo(-3.50, 0.001));
    expect(row.replayGainAlbumDb, closeTo(-2.10, 0.001));

    final logContent = await CrashLogger.readLog();
    final scanRgLines = logContent
        .split('\n')
        .where((line) => line.contains('pasada=scan fase=amr.readAllMetadata'))
        .toList();
    expect(scanRgLines, hasLength(1));
    expect(scanRgLines.single, contains('llamadas=1'));
  }, timeout: const Timeout(Duration(seconds: 60)));
}

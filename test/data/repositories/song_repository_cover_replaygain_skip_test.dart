import 'dart:io';

import 'package:drift/native.dart' show NativeDatabase;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:nexo/core/utils/crash_logger.dart';
import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/song_repository_impl.dart';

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
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
      'single-pass scan extracts embedded cover art and ReplayGain without '
      'spawning a separate covers pass', () async {
    final musicDir = Directory(p.join(tempDir.path, 'music'));
    await musicDir.create(recursive: true);
    final source = File('test/fixtures/t9_amr/10_with_cover.flac');
    expect(source.existsSync(), isTrue);

    final target = File(p.join(musicDir.path, '10_with_cover.flac'));
    await source.copy(target.path);
    final canonicalPath = p.normalize(target.resolveSymbolicLinksSync());

    final result = await repo.indexDirectories([musicDir.path]);
    expect(result.isOk, isTrue);

    final logLines = (await CrashLogger.readLog()).split('\n');
    final coversLines =
        logLines.where((line) => line.contains('pasada=covers')).toList();
    expect(
      coversLines,
      isEmpty,
      reason: 'Single-pass scan must not run a separate pasada=covers.',
    );

    final readMetaLine = logLines.singleWhere(
      (line) => line.contains('pasada=scan fase=amr.readMetadata'),
    );
    expect(readMetaLine, contains('llamadas=1'));

    final rgLine = logLines.singleWhere(
      (line) => line.contains('pasada=scan fase=amr.readAllMetadata'),
    );
    expect(rgLine, contains('llamadas=1'));

    final cacheLine = logLines.singleWhere(
      (line) => line.contains('pasada=scan fase=cacheCoverArt'),
    );
    expect(cacheLine, contains('llamadas=1'));

    final row = await (db.select(db.songs)
          ..where((t) => t.filePath.equals(canonicalPath)))
        .getSingle();
    expect(row.coverArtPath, isNotNull);
    expect(File(row.coverArtPath!).existsSync(), isTrue);
    expect(row.hasNoCover, isFalse);
    expect(row.replayGainTrackDb, closeTo(-3.50, 0.001));
    expect(row.replayGainAlbumDb, closeTo(-2.10, 0.001));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test(
      'rescan of already-resolved song skips cover extraction while keeping '
      'ReplayGain and cached cover', () async {
    final musicDir = Directory(p.join(tempDir.path, 'music_rescan'));
    await musicDir.create(recursive: true);
    final source = File('test/fixtures/t9_amr/10_with_cover.flac');
    expect(source.existsSync(), isTrue);

    final target = File(p.join(musicDir.path, 'track.flac'));
    await source.copy(target.path);
    final canonicalPath = p.normalize(target.resolveSymbolicLinksSync());

    final firstResult = await repo.indexDirectories([musicDir.path]);
    expect(firstResult.isOk, isTrue);
    final initialRow = await (db.select(db.songs)
          ..where((t) => t.filePath.equals(canonicalPath)))
        .getSingle();
    expect(initialRow.coverArtPath, isNotNull);

    await CrashLogger.clearLog();

    final secondResult = await repo.indexDirectories([musicDir.path]);
    expect(secondResult.isOk, isTrue);

    final logLines = (await CrashLogger.readLog()).split('\n');
    final cacheLine = logLines.singleWhere(
      (line) => line.contains('pasada=scan fase=cacheCoverArt'),
    );
    expect(cacheLine, contains('llamadas=0'));
    expect(logLines.where((l) => l.contains('pasada=covers')), isEmpty);

    final afterRow = await (db.select(db.songs)
          ..where((t) => t.filePath.equals(canonicalPath)))
        .getSingle();
    expect(afterRow.coverArtPath, initialRow.coverArtPath);
    expect(afterRow.replayGainTrackDb, closeTo(-3.50, 0.001));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test(
      'scan skips amr.readAllMetadata for MP3 while reading ReplayGain for '
      'FLAC', () async {
    final musicDir = Directory(p.join(tempDir.path, 'music_mixed'));
    await musicDir.create(recursive: true);

    final flacSource = File('test/fixtures/t9_amr/01_flac_replaygain.flac');
    final mp3Source = File('test/fixtures/t9_amr/03_mp3_with_rg_tags.mp3');
    expect(flacSource.existsSync(), isTrue);
    expect(mp3Source.existsSync(), isTrue);

    final flacTarget = File(p.join(musicDir.path, 'track.flac'));
    final mp3Target = File(p.join(musicDir.path, 'track.mp3'));
    await flacSource.copy(flacTarget.path);
    await mp3Source.copy(mp3Target.path);

    final flacPath = p.normalize(flacTarget.resolveSymbolicLinksSync());
    final mp3Path = p.normalize(mp3Target.resolveSymbolicLinksSync());

    final result = await repo.indexDirectories([musicDir.path]);
    expect(result.isOk, isTrue);

    final flacRow = await (db.select(db.songs)
          ..where((t) => t.filePath.equals(flacPath)))
        .getSingle();
    expect(flacRow.replayGainTrackDb, closeTo(-3.50, 0.001));
    expect(flacRow.replayGainAlbumDb, closeTo(-2.10, 0.001));

    final mp3Row = await (db.select(db.songs)
          ..where((t) => t.filePath.equals(mp3Path)))
        .getSingle();
    expect(mp3Row.replayGainTrackDb, isNull);
    expect(mp3Row.replayGainAlbumDb, isNull);

    final logContent = await CrashLogger.readLog();
    final scanMetaLine = logContent.split('\n').singleWhere(
        (line) => line.contains('pasada=scan fase=amr.readMetadata'));
    expect(scanMetaLine, contains('llamadas=2'));

    final scanRgLine = logContent.split('\n').singleWhere(
        (line) => line.contains('pasada=scan fase=amr.readAllMetadata'));
    expect(scanRgLine, contains('llamadas=1'));
  }, timeout: const Timeout(Duration(seconds: 60)));
}

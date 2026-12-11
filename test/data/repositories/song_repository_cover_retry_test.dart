import 'dart:io';

import 'package:drift/native.dart' show NativeDatabase;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/song_repository_impl.dart';
import 'package:nexo/data/sources/metadata_datasource.dart';
import 'package:nexo/domain/entities/audio_format.dart';

import '../../domain/repositories/fakes/fake_library_folder_repository.dart';

/// Regression test: a picture that is found in a file but cannot be written
/// to the cover cache must not mark its song as "no cover". The song has to
/// stay eligible for the next cover pass.
///
/// The write is made to fail deterministically by occupying the cache file
/// name of the picture with a directory. File.exists() is false for a
/// directory, and writing a file over a directory throws.
void main() {
  late Directory tempDir;
  late AppDatabase db;
  late String cacheDir;
  late String pathWithCover;
  late String pathWithoutCover;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nexo_cover_retry_test_');
    cacheDir = p.join(tempDir.path, 'covers');

    final fixtureDir = p.absolute('test/fixtures/t9_amr');
    pathWithCover = p.join(fixtureDir, '10_with_cover.flac');
    pathWithoutCover = p.join(fixtureDir, '01_flac_replaygain.flac');

    db = AppDatabase(NativeDatabase.memory());
    await _insertPendingSong(db, pathWithCover);
    await _insertPendingSong(db, pathWithoutCover);
  });

  tearDown(() async {
    await db.close();
    await tempDir.delete(recursive: true);
  });

  test(
      'a picture that cannot be persisted keeps its song retryable, and the '
      'next cover pass recovers it', () async {
    // Fixtures are tracked in git: a missing one must fail, never skip.
    for (final path in [pathWithCover, pathWithoutCover]) {
      expect(File(path).existsSync(), isTrue,
          reason: 'Missing T9 fixture: $path');
    }

    // Arrange: occupy the cache name of the embedded picture with a directory.
    final metadata = await const MetadataDatasource().read(File(pathWithCover));
    final cover = metadata.coverArtBytes;
    expect(cover, isNotNull,
        reason: '10_with_cover.flac must embed a picture for this test');
    final target = p.join(cacheDir, '${computeCoverId(cover!)}.jpg');
    Directory(target).createSync(recursive: true);

    final repo = SongRepositoryImpl(
      db,
      coverArtCacheDirectory: cacheDir,
      libraryFolderRepository: FakeLibraryFolderRepository(),
      enableBackgroundCoverExtraction: false,
    );

    // Act 1: the first cover pass runs with the write blocked.
    await repo.startBackgroundCoverExtractionForTest();

    // Assert 1: the song whose picture could not be written stays retryable.
    // On HEAD this fails: hasNoCover is stored as true.
    final withCover = await _rowFor(db, pathWithCover);
    expect(withCover.coverArtPath, isNull);
    expect(withCover.hasNoCover, isFalse,
        reason: 'A picture that could not be persisted must keep its song '
            'retryable, so hasNoCover must stay false.');

    // Assert 1 (control): a file with no embedded picture is still marked.
    final withoutCover = await _rowFor(db, pathWithoutCover);
    expect(withoutCover.coverArtPath, isNull);
    expect(withoutCover.hasNoCover, isTrue,
        reason: 'A file with no embedded picture must be marked as no cover.');

    // Act 2: the cause disappears and the next pass must retry the picture.
    Directory(target).deleteSync();
    await repo.startBackgroundCoverExtractionForTest();

    // Assert 2: the picture is persisted and linked to its song.
    final recovered = await _rowFor(db, pathWithCover);
    expect(recovered.coverArtPath, target);
    expect(File(target).existsSync(), isTrue);
    expect((await _rowFor(db, pathWithoutCover)).hasNoCover, isTrue);
  }, timeout: const Timeout(Duration(seconds: 60)));
}

Future<void> _insertPendingSong(AppDatabase db, String filePath) async {
  await db.into(db.songs).insert(
        SongsCompanion.insert(
          title: p.basenameWithoutExtension(filePath),
          trackArtistId: 'Artist',
          durationMs: 1000,
          filePath: filePath,
          format: AudioFormat.flac,
          fileSizeBytes: 1000,
          genreNames: const [],
          dateAddedUtcMs: 0,
        ),
      );
}

Future<SongRow> _rowFor(AppDatabase db, String filePath) {
  return (db.select(db.songs)..where((t) => t.filePath.equals(filePath)))
      .getSingle();
}

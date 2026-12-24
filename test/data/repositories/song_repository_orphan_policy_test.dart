import 'dart:io';
import 'dart:isolate';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/song_repository_impl.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/repositories/song_repository.dart';
import 'package:nexo/domain/value_objects/album_id.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

import '../../domain/repositories/fakes/fake_library_folder_repository.dart';

Future<void> _stubWorkerSpawner(
  List<ScanWorkerFileInput> files,
  String coverArtCacheDirectory,
  SendPort sendPort,
) async {
  for (final item in files) {
    final stat = await File(item.path).stat();
    final title = p.basenameWithoutExtension(item.path);
    final song = Song.create(
      id: const SongId(0),
      title: title,
      trackArtistId: const ArtistId('Test Artist'),
      albumId: const AlbumId('Test Album'),
      duration: const Duration(minutes: 3),
      filePath: item.path,
      format: item.format,
      fileSizeBytes: stat.size,
      fileModifiedUtc: stat.modified.toUtc(),
      genreNames: const ['Indie'],
      dateAddedUtc: DateTime.utc(2026, 1, 1),
      sectionKey: title.isEmpty ? '#' : title[0].toUpperCase(),
    ).valueOrNull!;
    sendPort.send((song: song, updateCover: false));
  }
  sendPort.send('DONE');
}

Future<File> _createAudioFile(Directory dir, String name) async {
  final file = File(p.join(dir.path, name));
  await file.parent.create(recursive: true);
  await file.writeAsBytes(const <int>[1, 2, 3, 4]);
  return file;
}

void main() {
  late AppDatabase db;
  late Directory tempRoot;
  late Directory cacheDir;
  late FakeLibraryFolderRepository folderRepo;
  late SongRepositoryImpl repo;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('nexo_orphan_policy_');
    cacheDir = Directory(p.join(tempRoot.path, 'covers'))..createSync();
    db = AppDatabase(NativeDatabase.memory());
    folderRepo = FakeLibraryFolderRepository();
    repo = SongRepositoryImpl(
      db,
      coverArtCacheDirectory: cacheDir.path,
      libraryFolderRepository: folderRepo,
      scanWorkerSpawner: _stubWorkerSpawner,
      scanLogEvent: (_, __) {},
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  test(
      'refresh marks deleted and renamed/moved files as is_missing = 1 without '
      'hard-deleting and hides them from library queries', () async {
    final musicDir = Directory(p.join(tempRoot.path, 'music'))..createSync();
    final f1 = await _createAudioFile(musicDir, 'track_one.mp3');
    final f2 = await _createAudioFile(musicDir, 'track_two.mp3');
    await folderRepo.addIndexedFolder(musicDir.path);

    final initialRefresh = await repo.refresh();
    expect(initialRefresh.isOk, isTrue);

    final initialSongs = (await repo.getAllSongs()).valueOrNull!;
    expect(initialSongs.length, 2);
    final oneId = initialSongs.firstWhere((s) => s.filePath == f1.path).id;
    final twoId = initialSongs.firstWhere((s) => s.filePath == f2.path).id;

    // Delete track_one, rename/move track_two -> nested/track_two_moved.mp3
    await f1.delete();
    await Directory(p.join(musicDir.path, 'nested')).create(recursive: true);
    await f2.rename(p.join(musicDir.path, 'nested', 'track_two_moved.mp3'));

    final secondRefresh = await repo.refresh();
    expect(secondRefresh.isOk, isTrue);

    // Rows are preserved in SQLite with is_missing = 1 (never hard-deleted).
    final rawRows = await db.select(db.songs).get();
    expect(rawRows.length, 3);
    expect(
      rawRows.where((r) => r.id == oneId.value).single.isMissing,
      isTrue,
    );
    expect(
      rawRows.where((r) => r.id == twoId.value).single.isMissing,
      isTrue,
    );
    expect((await repo.getSongById(oneId)).valueOrNull?.isMissing, isTrue);

    // Library-facing queries only expose active (is_missing = 0) songs.
    final active = (await repo.getAllSongs()).valueOrNull!;
    expect(active.map((s) => s.title).toList(), ['track_two_moved']);
    expect((await repo.watchSongsCount().first).valueOrNull, 1);
    expect(
      (await repo.watchSongsWindow(offset: 0, limit: 50).first)
          .valueOrNull
          ?.length,
      1,
    );
    expect(
      (await repo.watchAlphabeticalIndex().first).valueOrNull,
      [('T', 0)],
    );
    expect((await repo.searchSongs('track').then((r) => r.valueOrNull))?.length,
        1);
    expect(
        (await repo.searchArtists('Test').then((r) => r.valueOrNull))?.length,
        1);
    expect((await repo.searchAlbums('Test').then((r) => r.valueOrNull))?.length,
        1);
    expect(
      (await repo.watchAllAlbums().first).valueOrNull?.single.songCount,
      1,
    );
    expect(
      (await repo.watchAllArtists().first).valueOrNull?.single.songCount,
      1,
    );
    expect(
      (await repo.watchAllGenres().first).valueOrNull?.single.songCount,
      1,
    );
    expect(
      (await repo.watchAllFolders().first).valueOrNull?.single.songCount,
      1,
    );
    expect(
      (await repo.watchSongsByArtist(const ArtistId('Test Artist')).first)
          .valueOrNull
          ?.length,
      1,
    );
    expect(
      (await repo.watchSongsByAlbum(const AlbumId('Test Album')).first)
          .valueOrNull
          ?.length,
      1,
    );
    expect(
      (await repo.watchSongsByFolder(musicDir.path).first).valueOrNull?.length,
      1,
    );
    expect(
      (await repo.watchSongsCountByGenre('Indie').first).valueOrNull,
      1,
    );
    expect(
      (await repo.watchSongsByGenre('Indie', offset: 0, limit: 50).first)
          .valueOrNull
          ?.length,
      1,
    );
    expect(
      (await repo.getSongsByGenre('Indie')).valueOrNull?.length,
      1,
    );
    expect(
      (await repo
              .watchSongsCountByMultiArtist('Test Artist',
                  role: MultiArtistRole.all)
              .first)
          .valueOrNull,
      1,
    );
    expect(
      (await repo
              .watchSongsByMultiArtist(
                'Test Artist',
                role: MultiArtistRole.all,
                offset: 0,
                limit: 50,
              )
              .first)
          .valueOrNull
          ?.length,
      1,
    );
    expect(
      (await repo.getSongsByMultiArtist('Test Artist')).valueOrNull?.length,
      1,
    );

    // Restoring track_one at its original path clears is_missing and keeps its id.
    await _createAudioFile(musicDir, 'track_one.mp3');
    await repo.refresh();
    final restored = (await repo.getSongById(oneId)).valueOrNull!;
    expect(restored.isMissing, isFalse);
    expect(restored.id, oneId);
    expect((await repo.watchSongsCount().first).valueOrNull, 2);
  });

  test(
      'refresh marks songs under excluded or removed folders as missing, '
      'while indexDirectories leaves other indexed folders untouched',
      () async {
    final folderA = Directory(p.join(tempRoot.path, 'folderA'))..createSync();
    final folderASub = Directory(p.join(folderA.path, 'podcasts'))
      ..createSync();
    final folderB = Directory(p.join(tempRoot.path, 'folderB'))..createSync();

    await _createAudioFile(folderA, 'a1.mp3');
    await _createAudioFile(folderASub, 'ep1.mp3');
    await _createAudioFile(folderB, 'b1.mp3');

    await folderRepo.addIndexedFolder(folderA.path);
    await folderRepo.addIndexedFolder(folderB.path);
    await repo.refresh();
    expect((await repo.watchSongsCount().first).valueOrNull, 3);

    // Subset scan via indexDirectories([folderB]) must not hide folderA songs.
    await _createAudioFile(folderB, 'b2.mp3');
    await repo.indexDirectories([folderB.path]);
    expect((await repo.watchSongsCount().first).valueOrNull, 4);

    // Exclude folderA/podcasts and remove folderB, then refresh.
    await folderRepo.addExcludedFolder(folderASub.path);
    await folderRepo.removeIndexedFolder(folderB.path);
    await repo.refresh();

    final remaining = (await repo.getAllSongs()).valueOrNull!;
    expect(remaining.map((s) => s.title).toList(), ['a1']);

    // Removing the last indexed folder leaves 0 active songs (all marked missing).
    await folderRepo.removeIndexedFolder(folderA.path);
    await repo.refresh();
    expect((await repo.watchSongsCount().first).valueOrNull, 0);
    expect((await db.select(db.songs).get()).length, 4);
  });
}

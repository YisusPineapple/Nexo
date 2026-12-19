import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/playlist_repository_impl.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/playlist.dart';
import 'package:nexo/domain/value_objects/playlist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

void main() {
  late AppDatabase db;
  late PlaylistRepositoryImpl repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    repo = PlaylistRepositoryImpl(db);

    for (final id in [1, 2, 3]) {
      await db.into(db.songs).insert(
            SongsCompanion.insert(
              id: Value(id),
              title: 'Song $id',
              trackArtistId: 'Artist',
              durationMs: 180000,
              filePath: '/music/song_$id.mp3',
              format: AudioFormat.mp3,
              fileSizeBytes: 1024,
              genreNames: const [],
              dateAddedUtcMs: 0,
            ),
          );
    }
  });

  tearDown(() async {
    await db.close();
  });

  Playlist createPlaylist(String id, String name) {
    return Playlist.create(
      id: PlaylistId(id),
      name: name,
      dateCreated: DateTime.utc(2026, 1, 1),
    ).valueOrNull!;
  }

  group('PlaylistRepositoryImpl', () {
    test('addSongToPlaylist uses MAX(position) + 1 and keeps duplicates',
        () async {
      final pl = createPlaylist('p1', 'Mix');
      await repo.savePlaylist(pl);

      await db.into(db.playlistSongs).insert(
            PlaylistSongsCompanion.insert(
              playlistId: 'p1',
              position: 5,
              songId: 3,
            ),
          );

      final addRes = await repo.addSongToPlaylist(
        const PlaylistId('p1'),
        const SongId(1),
      );
      expect(addRes.isOk, isTrue);

      final dupRes = await repo.addSongToPlaylist(
        const PlaylistId('p1'),
        const SongId(3),
      );
      expect(dupRes.isOk, isTrue);

      final songs =
          (await repo.getPlaylistSongs(const PlaylistId('p1'))).valueOrNull!;
      expect(songs.map((s) => s.id.value).toList(), [3, 1, 3]);
    });

    test('removeSongFromPlaylist compacts positions without PK collisions',
        () async {
      final pl = createPlaylist('p1', 'Mix');
      await repo.savePlaylist(pl);
      await repo.addSongToPlaylist(const PlaylistId('p1'), const SongId(3));
      await repo.addSongToPlaylist(const PlaylistId('p1'), const SongId(1));
      await repo.addSongToPlaylist(const PlaylistId('p1'), const SongId(2));

      final removeRes = await repo.removeSongFromPlaylist(
        const PlaylistId('p1'),
        0,
      );
      expect(removeRes.isOk, isTrue);

      final rows = await (db.select(db.playlistSongs)
            ..where((t) => t.playlistId.equals('p1'))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .get();
      expect(rows.map((r) => r.position).toList(), [0, 1]);
      expect(rows.map((r) => r.songId).toList(), [1, 2]);
    });

    test('removeSongFromPlaylist on non-existent position is a no-op',
        () async {
      final pl = createPlaylist('p1', 'Mix');
      await repo.savePlaylist(pl);
      await repo.addSongToPlaylist(const PlaylistId('p1'), const SongId(1));

      final res = await repo.removeSongFromPlaylist(
        const PlaylistId('p1'),
        99,
      );
      expect(res.isOk, isTrue);

      final songs =
          (await repo.getPlaylistSongs(const PlaylistId('p1'))).valueOrNull!;
      expect(songs.map((s) => s.id.value).toList(), [1]);
    });

    test('reorderPlaylist updates track order accurately', () async {
      final pl = createPlaylist('p1', 'Mix');
      await repo.savePlaylist(pl);
      await repo.addSongToPlaylist(const PlaylistId('p1'), const SongId(1));
      await repo.addSongToPlaylist(const PlaylistId('p1'), const SongId(2));
      await repo.addSongToPlaylist(const PlaylistId('p1'), const SongId(3));

      final res = await repo.reorderPlaylist(const PlaylistId('p1'), 2, 0);
      expect(res.isOk, isTrue);

      final songs =
          (await repo.getPlaylistSongs(const PlaylistId('p1'))).valueOrNull!;
      expect(songs.map((s) => s.id.value).toList(), [3, 1, 2]);
    });

    test('returns Err(UnexpectedFailure) when DB is closed', () async {
      await db.close();
      final res = await repo.getAllPlaylists();
      expect(res.isErr, isTrue);
      expect(
        res.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });
  });
}

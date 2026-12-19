import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/playlist.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/repositories/playlist_repository.dart';
import 'package:nexo/domain/usecases/playlist_usecases.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/playlist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:path/path.dart' as p;

import '../repositories/fakes/fake_song_repository.dart';

Song _song(int id, String path) {
  return Song.create(
    id: SongId(id),
    title: 'Title $id',
    trackArtistId: const ArtistId('Artist'),
    duration: const Duration(minutes: 3),
    filePath: path,
    format: AudioFormat.mp3,
    fileSizeBytes: 1000,
    dateAddedUtc: DateTime.utc(2026, 1, 1),
  ).valueOrNull!;
}

class _FakePlaylistRepository implements PlaylistRepository {
  Failure? failSaveWith;
  Failure? failAddWith;
  final List<Playlist> savedPlaylists = [];
  final Map<String, List<SongId>> playlistSongIds = {};

  @override
  Future<Result<List<Playlist>, Failure>> getAllPlaylists() async =>
      Ok(List.unmodifiable(savedPlaylists));

  @override
  Future<Result<Playlist, Failure>> getPlaylistById(PlaylistId id) async {
    for (final pl in savedPlaylists) {
      if (pl.id == id) {
        return Ok(pl);
      }
    }
    return const Err(NotFoundFailure('Playlist not found.'));
  }

  @override
  Future<Result<void, Failure>> savePlaylist(Playlist playlist) async {
    if (failSaveWith != null) {
      return Err(failSaveWith!);
    }
    savedPlaylists.removeWhere((p) => p.id == playlist.id);
    savedPlaylists.add(playlist);
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> deletePlaylist(PlaylistId id) async {
    savedPlaylists.removeWhere((p) => p.id == id);
    return const Ok(null);
  }

  @override
  Future<Result<List<Song>, Failure>> getPlaylistSongs(PlaylistId id) async =>
      const Ok([]);

  @override
  Future<Result<void, Failure>> addSongToPlaylist(
    PlaylistId playlistId,
    SongId songId,
  ) async {
    if (failAddWith != null) {
      return Err(failAddWith!);
    }
    playlistSongIds.putIfAbsent(playlistId.value, () => []).add(songId);
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> removeSongFromPlaylist(
    PlaylistId playlistId,
    int position,
  ) async =>
      const Ok(null);

  @override
  Future<Result<void, Failure>> reorderPlaylist(
    PlaylistId playlistId,
    int oldIndex,
    int newIndex,
  ) async =>
      const Ok(null);
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nexo_playlist_uc_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('CreatePlaylistUseCase rejects blank names', () async {
    final repo = _FakePlaylistRepository();
    final useCase = CreatePlaylistUseCase(repo);

    final res = await useCase.call('   ');

    expect(res.isErr, isTrue);
    expect(
      res.when(ok: (_) => null, err: (e) => e),
      isA<ValidationFailure>(),
    );
  });

  test('ImportPlaylistUseCase propagates savePlaylist Err', () async {
    final songPath = p.join(tempDir.path, 'track1.mp3');
    final m3u = File(p.join(tempDir.path, 'mix.m3u8'));
    await m3u.writeAsString('#EXTM3U\ntrack1.mp3\n');

    final playlistRepo = _FakePlaylistRepository()
      ..failSaveWith = const UnexpectedFailure('disk full');
    final songRepo = FakeSongRepository(initialSongs: [_song(1, songPath)]);

    final useCase = ImportPlaylistUseCase(playlistRepo, songRepo);
    final res = await useCase.call(m3u.path);

    expect(res.isErr, isTrue);
    expect(
      res.when(ok: (_) => null, err: (e) => e.message),
      'disk full',
    );
  });

  test('ImportPlaylistUseCase propagates addSongToPlaylist Err', () async {
    final songPath = p.join(tempDir.path, 'track1.mp3');
    final m3u = File(p.join(tempDir.path, 'mix.m3u8'));
    await m3u.writeAsString('#EXTM3U\ntrack1.mp3\n');

    final playlistRepo = _FakePlaylistRepository()
      ..failAddWith = const UnexpectedFailure('write failed');
    final songRepo = FakeSongRepository(initialSongs: [_song(1, songPath)]);

    final useCase = ImportPlaylistUseCase(playlistRepo, songRepo);
    final res = await useCase.call(m3u.path);

    expect(res.isErr, isTrue);
    expect(
      res.when(ok: (_) => null, err: (e) => e.message),
      'write failed',
    );
  });

  test('ImportPlaylistUseCase imports matching relative entries', () async {
    final songPath = p.join(tempDir.path, 'sub', 'track1.mp3');
    final m3u = File(p.join(tempDir.path, 'roadtrip.m3u8'));
    await m3u.writeAsString(
        '#EXTM3U\n\n#EXTINF:180,Artist - Title\nsub/track1.mp3\nmissing.mp3\n');

    final playlistRepo = _FakePlaylistRepository();
    final songRepo = FakeSongRepository(initialSongs: [_song(1, songPath)]);

    final useCase = ImportPlaylistUseCase(playlistRepo, songRepo);
    final res = await useCase.call(m3u.path);

    expect(res.isOk, isTrue);
    expect(playlistRepo.savedPlaylists.single.name, 'roadtrip');
    final id = playlistRepo.savedPlaylists.single.id.value;
    expect(playlistRepo.playlistSongIds[id], [const SongId(1)]);
  });
}

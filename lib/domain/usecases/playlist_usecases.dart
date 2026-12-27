import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/playlist.dart';
import '../entities/song.dart';
import '../repositories/playlist_repository.dart';
import '../repositories/song_repository.dart';
import '../value_objects/playlist_id.dart';
import '../value_objects/song_id.dart';
import 'use_case.dart';

final class CreatePlaylistUseCase implements UseCase<void, String> {
  CreatePlaylistUseCase(this._repository);
  final PlaylistRepository _repository;

  @override
  Future<Result<void, Failure>> call(String name) async {
    final id = PlaylistId(DateTime.now().millisecondsSinceEpoch.toString());
    final playlistResult = Playlist.create(
      id: id,
      name: name,
      dateCreated: DateTime.now(),
    );

    return playlistResult
        .asyncAndThen((playlist) => _repository.savePlaylist(playlist));
  }
}

final class DeletePlaylistUseCase implements UseCase<void, PlaylistId> {
  DeletePlaylistUseCase(this._repository);
  final PlaylistRepository _repository;

  @override
  Future<Result<void, Failure>> call(PlaylistId id) {
    return _repository.deletePlaylist(id);
  }
}

typedef AddSongParams = ({PlaylistId playlistId, SongId songId});

final class AddSongToPlaylistUseCase implements UseCase<void, AddSongParams> {
  AddSongToPlaylistUseCase(this._repository);
  final PlaylistRepository _repository;

  @override
  Future<Result<void, Failure>> call(AddSongParams params) {
    return _repository.addSongToPlaylist(params.playlistId, params.songId);
  }
}

typedef RemoveSongParams = ({PlaylistId playlistId, int position});

final class RemoveSongFromPlaylistUseCase
    implements UseCase<void, RemoveSongParams> {
  RemoveSongFromPlaylistUseCase(this._repository);
  final PlaylistRepository _repository;

  @override
  Future<Result<void, Failure>> call(RemoveSongParams params) {
    return _repository.removeSongFromPlaylist(
      params.playlistId,
      params.position,
    );
  }
}

typedef RestoreSongParams = ({
  PlaylistId playlistId,
  SongId songId,
  int position,
});

/// Re-inserts a removed song (Undo action) and moves it back to its previous
/// [position] when possible.
final class RestoreSongToPlaylistUseCase
    implements UseCase<void, RestoreSongParams> {
  RestoreSongToPlaylistUseCase(this._repository);
  final PlaylistRepository _repository;

  @override
  Future<Result<void, Failure>> call(RestoreSongParams params) async {
    final addResult =
        await _repository.addSongToPlaylist(params.playlistId, params.songId);
    if (addResult.isErr) {
      return addResult;
    }

    if (params.position < 0) {
      return const Ok(null);
    }

    final songsResult = await _repository.getPlaylistSongs(params.playlistId);
    final List<Song> songs;
    switch (songsResult) {
      case Err(error: final e):
        return Err(e);
      case Ok(value: final v):
        songs = v;
    }

    final lastIndex = songs.length - 1;
    if (lastIndex <= 0 || params.position >= lastIndex) {
      return const Ok(null);
    }

    return _repository.reorderPlaylist(
      params.playlistId,
      lastIndex,
      params.position,
    );
  }
}

typedef RenamePlaylistParams = ({PlaylistId id, String newName});

final class RenamePlaylistUseCase
    implements UseCase<void, RenamePlaylistParams> {
  RenamePlaylistUseCase(this._repository);
  final PlaylistRepository _repository;

  @override
  Future<Result<void, Failure>> call(RenamePlaylistParams params) async {
    if (params.newName.trim().isEmpty) {
      return const Err(ValidationFailure('Playlist name cannot be empty.'));
    }

    final playlistResult = await _repository.getPlaylistById(params.id);
    return playlistResult.asyncAndThen((playlist) async {
      final updated = playlist.copyWith(name: params.newName.trim());
      return _repository.savePlaylist(updated);
    });
  }
}

typedef ExportPlaylistParams = ({PlaylistId id, String exportDirectory});

final class ExportPlaylistUseCase
    implements UseCase<void, ExportPlaylistParams> {
  ExportPlaylistUseCase(this._repository);
  final PlaylistRepository _repository;

  @override
  Future<Result<void, Failure>> call(ExportPlaylistParams params) async {
    final playlistResult = await _repository.getPlaylistById(params.id);
    final Playlist playlist;
    switch (playlistResult) {
      case Err(error: final e):
        return Err(e);
      case Ok(value: final v):
        playlist = v;
    }

    final songsResult = await _repository.getPlaylistSongs(params.id);
    final List<Song> songs;
    switch (songsResult) {
      case Err(error: final e):
        return Err(e);
      case Ok(value: final v):
        songs = v;
    }

    try {
      final file =
          File(p.join(params.exportDirectory, '${playlist.name}.m3u8'));
      final buffer = StringBuffer();
      buffer.writeln('#EXTM3U');

      for (final song in songs) {
        buffer.writeln(
          '#EXTINF:${song.duration.inSeconds},${song.trackArtistId.value} - ${song.title}',
        );
        final relativePath = p.relative(
          song.filePath,
          from: params.exportDirectory,
        );
        buffer.writeln(relativePath);
      }

      await file.writeAsString(buffer.toString());
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to export playlist: $e'));
    }
  }
}

final class ImportPlaylistUseCase implements UseCase<void, String> {
  ImportPlaylistUseCase(this._playlistRepo, this._songRepo);
  final PlaylistRepository _playlistRepo;
  final SongRepository _songRepo;

  @override
  Future<Result<void, Failure>> call(String m3uFilePath) async {
    try {
      final file = File(m3uFilePath);
      if (!await file.exists()) {
        return const Err(ValidationFailure('Playlist file does not exist.'));
      }

      final lines = await file.readAsLines();
      final m3uDir = p.dirname(m3uFilePath);

      final allSongsResult = await _songRepo.getAllSongs();
      final List<Song> allSongs;
      switch (allSongsResult) {
        case Err(error: final e):
          return Err(e);
        case Ok(value: final list):
          allSongs = list;
      }

      final pathMap = <String, SongId>{
        for (final s in allSongs) p.normalize(s.filePath): s.id,
      };

      final matchedSongIds = <SongId>[];

      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty || trimmed.startsWith('#')) {
          continue;
        }

        final absolutePath = p.normalize(
          p.isAbsolute(trimmed) ? trimmed : p.join(m3uDir, trimmed),
        );

        final songId = pathMap[absolutePath];
        if (songId != null) {
          matchedSongIds.add(songId);
        }
      }

      if (matchedSongIds.isEmpty) {
        return const Err(
          ValidationFailure(
            'No matching songs found in the library for this playlist.',
          ),
        );
      }

      final playlistName = p.basenameWithoutExtension(m3uFilePath);
      final playlistId =
          PlaylistId(DateTime.now().millisecondsSinceEpoch.toString());
      final playlistResult = Playlist.create(
        id: playlistId,
        name: playlistName,
        dateCreated: DateTime.now(),
      );

      final Playlist playlist;
      switch (playlistResult) {
        case Err(error: final e):
          return Err(e);
        case Ok(value: final v):
          playlist = v;
      }

      final saveResult = await _playlistRepo.savePlaylist(playlist);
      if (saveResult.isErr) {
        return saveResult;
      }

      for (final sid in matchedSongIds) {
        final addResult =
            await _playlistRepo.addSongToPlaylist(playlistId, sid);
        if (addResult.isErr) {
          return addResult;
        }
      }

      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to import playlist: $e'));
    }
  }
}

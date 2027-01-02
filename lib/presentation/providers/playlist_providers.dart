import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/playlist.dart';
import '../../domain/entities/song.dart';
import '../../domain/usecases/playlist_usecases.dart';
import '../../domain/value_objects/playlist_id.dart';
import '../../domain/value_objects/song_id.dart';
import 'repository_providers.dart';

final playlistsProvider = FutureProvider<List<Playlist>>((ref) async {
  final repo = ref.watch(playlistRepositoryProvider);
  final result = await repo.getAllPlaylists();
  return result.when(ok: (playlists) => playlists, err: (e) => throw e);
});

final playlistSongsProvider =
    FutureProvider.family<List<Song>, String>((ref, playlistId) async {
  final repo = ref.watch(playlistRepositoryProvider);
  final result = await repo.getPlaylistSongs(PlaylistId(playlistId));
  return result.when(ok: (songs) => songs, err: (e) => throw e);
});

final playlistControllerProvider = Provider<PlaylistController>((ref) {
  return PlaylistController(ref);
});

class PlaylistController {
  PlaylistController(this._ref);
  final Ref _ref;

  Future<String?> createPlaylist(String name) async {
    final useCase =
        CreatePlaylistUseCase(_ref.read(playlistRepositoryProvider));
    final result = await useCase.call(name);
    if (result.isOk) {
      _ref.invalidate(playlistsProvider);
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  Future<String?> deletePlaylist(String id) async {
    final useCase =
        DeletePlaylistUseCase(_ref.read(playlistRepositoryProvider));
    final result = await useCase.call(PlaylistId(id));
    if (result.isOk) {
      _ref.invalidate(playlistsProvider);
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  /// [songId] is an int: the stable SQLite-assigned id introduced by
  /// schema 15. See SongId's docstring.
  Future<String?> addSong(String playlistId, int songId) async {
    final useCase =
        AddSongToPlaylistUseCase(_ref.read(playlistRepositoryProvider));
    final result = await useCase.call((
      playlistId: PlaylistId(playlistId),
      songId: SongId(songId),
    ));
    if (result.isOk) {
      _ref.invalidate(playlistSongsProvider(playlistId));
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  /// Adds multiple songs to [playlistId] in order, invalidating the playlist
  /// stream once when finished.
  Future<({int added, String? error})> addSongs(
    String playlistId,
    List<int> songIds,
  ) async {
    if (songIds.isEmpty) {
      return (added: 0, error: null);
    }
    final useCase =
        AddSongToPlaylistUseCase(_ref.read(playlistRepositoryProvider));
    final targetId = PlaylistId(playlistId);
    var added = 0;

    for (final songId in songIds) {
      final result = await useCase.call((
        playlistId: targetId,
        songId: SongId(songId),
      ));
      if (result.isErr) {
        if (added > 0) {
          _ref.invalidate(playlistSongsProvider(playlistId));
        }
        return (
          added: added,
          error: result.when(ok: (_) => null, err: (e) => e.message),
        );
      }
      added++;
    }

    _ref.invalidate(playlistSongsProvider(playlistId));
    return (added: added, error: null);
  }

  Future<String?> removeSong(String playlistId, int position) async {
    final useCase =
        RemoveSongFromPlaylistUseCase(_ref.read(playlistRepositoryProvider));
    final result = await useCase.call((
      playlistId: PlaylistId(playlistId),
      position: position,
    ));
    if (result.isOk) {
      _ref.invalidate(playlistSongsProvider(playlistId));
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  /// Removes multiple positions from [playlistId], deleting highest indices
  /// first so lower positions never shift during the loop.
  Future<String?> removeSongsAtPositions(
    String playlistId,
    List<int> positions,
  ) async {
    if (positions.isEmpty) {
      return null;
    }
    final sorted = positions.toSet().toList()..sort((a, b) => b.compareTo(a));
    final useCase =
        RemoveSongFromPlaylistUseCase(_ref.read(playlistRepositoryProvider));
    final targetId = PlaylistId(playlistId);

    for (final pos in sorted) {
      final result = await useCase.call((
        playlistId: targetId,
        position: pos,
      ));
      if (result.isErr) {
        _ref.invalidate(playlistSongsProvider(playlistId));
        return result.when(ok: (_) => null, err: (e) => e.message);
      }
    }

    _ref.invalidate(playlistSongsProvider(playlistId));
    return null;
  }

  Future<String?> restoreSong(
    String playlistId,
    int songId,
    int position,
  ) async {
    final useCase =
        RestoreSongToPlaylistUseCase(_ref.read(playlistRepositoryProvider));
    final result = await useCase.call((
      playlistId: PlaylistId(playlistId),
      songId: SongId(songId),
      position: position,
    ));
    if (result.isOk) {
      _ref.invalidate(playlistSongsProvider(playlistId));
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  Future<String?> renamePlaylist(String id, String newName) async {
    final useCase =
        RenamePlaylistUseCase(_ref.read(playlistRepositoryProvider));
    final result = await useCase.call((
      id: PlaylistId(id),
      newName: newName,
    ));
    if (result.isOk) {
      _ref.invalidate(playlistsProvider);
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  Future<String?> exportPlaylist(String id, String exportDirectory) async {
    final useCase =
        ExportPlaylistUseCase(_ref.read(playlistRepositoryProvider));
    final result = await useCase.call((
      id: PlaylistId(id),
      exportDirectory: exportDirectory,
    ));
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  Future<String?> importPlaylist(String filePath) async {
    final useCase = ImportPlaylistUseCase(
      _ref.read(playlistRepositoryProvider),
      _ref.read(songRepositoryProvider),
    );
    final result = await useCase.call(filePath);
    if (result.isOk) {
      _ref.invalidate(playlistsProvider);
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }
}

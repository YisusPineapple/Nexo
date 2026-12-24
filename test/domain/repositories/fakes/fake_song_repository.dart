import 'dart:async';

import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/artist_splitter.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/domain/entities/app_preferences.dart';
import 'package:nexo/domain/entities/library_aggregates.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/entities/song_sort_option.dart';
import 'package:nexo/domain/repositories/song_repository.dart';
import 'package:nexo/domain/value_objects/album_id.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

class FakeSongRepository implements SongRepository {
  FakeSongRepository({List<Song> initialSongs = const []})
      : _songs = List.of(initialSongs);

  final List<Song> _songs;
  bool failIndexing = false;
  int indexDirectoriesCallCount = 0;
  int clearCoverArtCacheCallCount = 0;
  PerformanceProfile lastProfile = PerformanceProfile.balanced;

  @override
  void setPerformanceProfile(PerformanceProfile profile) {
    lastProfile = profile;
  }

  @override
  Future<Result<void, Failure>> indexDirectories(
    List<String> directoryPaths, {
    void Function(int current, int total)? onProgress,
  }) async {
    indexDirectoriesCallCount++;
    if (failIndexing) {
      return const Err(UnexpectedFailure('Fake indexing failure.'));
    }
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> refresh({
    void Function(int current, int total)? onProgress,
    bool forceFullRescan = false,
  }) async {
    if (failIndexing) {
      return const Err(UnexpectedFailure('Fake refresh failure.'));
    }
    return const Ok(null);
  }

  @override
  Future<Result<void, Failure>> refreshFallbackMetadata({
    void Function(int current, int total)? onProgress,
  }) async {
    if (failIndexing) {
      return const Err(UnexpectedFailure('Fake refresh failure.'));
    }
    return const Ok(null);
  }

  @override
  Future<void> cancelBackgroundWork() async {}

  @override
  Future<Result<void, Failure>> clearCoverArtCache() async {
    clearCoverArtCacheCallCount++;
    if (failIndexing) {
      return const Err(UnexpectedFailure('Fake clear cover cache failure.'));
    }
    for (var i = 0; i < _songs.length; i++) {
      _songs[i] = Song.create(
        id: _songs[i].id,
        title: _songs[i].title,
        trackArtistId: _songs[i].trackArtistId,
        albumArtistId: _songs[i].albumArtistId,
        albumId: _songs[i].albumId,
        trackNumber: _songs[i].trackNumber,
        trackTotal: _songs[i].trackTotal,
        discNumber: _songs[i].discNumber,
        discTotal: _songs[i].discTotal,
        duration: _songs[i].duration,
        filePath: _songs[i].filePath,
        format: _songs[i].format,
        fileSizeBytes: _songs[i].fileSizeBytes,
        fileModifiedUtc: _songs[i].fileModifiedUtc,
        genreNames: _songs[i].genreNames,
        year: _songs[i].year,
        coverArtPath: null,
        silenceTrim: _songs[i].silenceTrim,
        replayGainTrackDb: _songs[i].replayGainTrackDb,
        replayGainAlbumDb: _songs[i].replayGainAlbumDb,
        dateAddedUtc: _songs[i].dateAddedUtc,
        isMissing: _songs[i].isMissing,
        lyricOffsetMs: _songs[i].lyricOffsetMs,
        hasNoCover: false,
        sectionKey: _songs[i].sectionKey,
        composer: _songs[i].composer,
        publisher: _songs[i].publisher,
        copyright: _songs[i].copyright,
        isrc: _songs[i].isrc,
        upc: _songs[i].upc,
        comment: _songs[i].comment,
        isExplicit: _songs[i].isExplicit,
      ).valueOrNull!;
    }
    return const Ok(null);
  }

  int _compare(Song a, Song b, SongSortOption option, bool isAscending) {
    int res;
    switch (option) {
      case SongSortOption.title:
        res = a.title.toLowerCase().compareTo(b.title.toLowerCase());
        break;
      case SongSortOption.artist:
        res = a.trackArtistId.value
            .toLowerCase()
            .compareTo(b.trackArtistId.value.toLowerCase());
        break;
      case SongSortOption.album:
        res = (a.albumId?.value ?? '')
            .toLowerCase()
            .compareTo((b.albumId?.value ?? '').toLowerCase());
        break;
      case SongSortOption.year:
        res = (a.year ?? 0).compareTo(b.year ?? 0);
        break;
      case SongSortOption.duration:
        res = a.duration.compareTo(b.duration);
        break;
      case SongSortOption.dateAdded:
        res = a.dateAddedUtc.compareTo(b.dateAddedUtc);
        break;
    }
    return isAscending ? res : -res;
  }

  List<Song> _sortedAndFiltered({
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
    String query = '',
  }) {
    final active = _songs.where((s) => !s.isMissing);
    final filtered = query.isEmpty
        ? active.toList()
        : active.where((s) {
            final q = query.toLowerCase();
            return s.title.toLowerCase().contains(q) ||
                s.trackArtistId.value.toLowerCase().contains(q) ||
                (s.albumId?.value ?? '').toLowerCase().contains(q);
          }).toList();
    filtered.sort((a, b) => _compare(a, b, sortOption, isAscending));
    return filtered;
  }

  List<Song> _songsForGenre(
    String genre, {
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) {
    if (genre.isEmpty) {
      return const [];
    }
    final filtered = _songs
        .where((s) => !s.isMissing && s.genreNames.contains(genre))
        .toList();
    filtered.sort((a, b) => _compare(a, b, sortOption, isAscending));
    return filtered;
  }

  List<Song> _songsForMultiArtist(
    String artistName, {
    MultiArtistRole role = MultiArtistRole.all,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) {
    final target = normalizeArtist(artistName);
    if (target.isEmpty) {
      return const [];
    }
    final filtered = _songs.where((song) {
      if (song.isMissing) {
        return false;
      }
      final artists = splitArtists(song.trackArtistId.value);
      if (artists.isEmpty) {
        return false;
      }
      return switch (role) {
        MultiArtistRole.all => artists.any((a) => normalizeArtist(a) == target),
        MultiArtistRole.main => normalizeArtist(artists.first) == target,
        MultiArtistRole.collaboration => artists.length > 1 &&
            normalizeArtist(artists.first) != target &&
            artists.skip(1).any((a) => normalizeArtist(a) == target),
      };
    }).toList();
    filtered.sort((a, b) => _compare(a, b, sortOption, isAscending));
    return filtered;
  }

  @override
  Future<Result<List<Song>, Failure>> getAllSongs({
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async {
    return Ok(List.unmodifiable(
        _sortedAndFiltered(sortOption: sortOption, isAscending: isAscending)));
  }

  @override
  Future<Result<Song, Failure>> getSongById(SongId id) async {
    for (final song in _songs) {
      if (song.id == id) {
        return Ok(song);
      }
    }
    return Err(NotFoundFailure('No song found with id "${id.value}".'));
  }

  @override
  Future<Result<List<Song>, Failure>> searchSongs(
    String query, {
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async {
    return Ok(_sortedAndFiltered(
      sortOption: sortOption,
      isAscending: isAscending,
      query: query,
    ));
  }

  @override
  Future<Result<List<String>, Failure>> searchArtists(String query) async {
    final normalized = query.toLowerCase();
    final matchingSongs = _songs.where((s) =>
        !s.isMissing &&
        (s.trackArtistId.value.toLowerCase().contains(normalized) ||
            s.title.toLowerCase().contains(normalized) ||
            (s.albumId?.value ?? '').toLowerCase().contains(normalized)));

    final artists =
        matchingSongs.map((s) => s.trackArtistId.value).toSet().toList();
    return Ok(artists);
  }

  @override
  Future<Result<List<String>, Failure>> searchAlbums(String query) async {
    final normalized = query.toLowerCase();
    final matchingSongs = _songs.where((s) =>
        !s.isMissing &&
        ((s.albumId?.value ?? '').toLowerCase().contains(normalized) ||
            s.title.toLowerCase().contains(normalized) ||
            s.trackArtistId.value.toLowerCase().contains(normalized)));

    final albums = matchingSongs
        .where((s) => s.albumId != null)
        .map((s) => s.albumId!.value)
        .toSet()
        .toList();
    return Ok(albums);
  }

  @override
  Future<Result<void, Failure>> updateLyricOffset(
      SongId id, int offsetMs) async {
    final index = _songs.indexWhere((s) => s.id == id);
    if (index != -1) {
      _songs[index] = _songs[index].copyWith(lyricOffsetMs: offsetMs);
      return const Ok(null);
    }
    return Err(NotFoundFailure('No song found with id "${id.value}".'));
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsWindow({
    required int offset,
    required int limit,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
    String query = '',
  }) async* {
    final sorted = _sortedAndFiltered(
      sortOption: sortOption,
      isAscending: isAscending,
      query: query,
    );
    if (offset >= sorted.length) {
      yield const Ok(<Song>[]);
      return;
    }
    final end = (offset + limit).clamp(0, sorted.length);
    yield Ok(List.unmodifiable(sorted.sublist(offset, end)));
  }

  @override
  Stream<Result<int, Failure>> watchSongsCount({String query = ''}) async* {
    final count = _sortedAndFiltered(query: query).length;
    yield Ok(count);
  }

  @override
  Stream<Result<List<(String, int)>, Failure>> watchAlphabeticalIndex({
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
    String query = '',
  }) async* {
    final sorted = _sortedAndFiltered(
      sortOption: sortOption,
      isAscending: isAscending,
      query: query,
    );

    final result = <(String, int)>[];
    var running = 0;
    String? currentLetter;

    for (final song in sorted) {
      if (song.sectionKey != currentLetter) {
        currentLetter = song.sectionKey;
        result.add((currentLetter, running));
      }
      running++;
    }

    yield Ok(result);
  }

  @override
  Stream<Result<List<Album>, Failure>> watchAllAlbums({
    AlbumSortOption sortOption = AlbumSortOption.name,
    bool isAscending = true,
  }) async* {
    final map = <String, Album>{};
    for (final song in _songs) {
      if (song.isMissing) {
        continue;
      }
      final albumId = song.albumId?.value;
      if (albumId == null) {
        continue;
      }
      if (!map.containsKey(albumId)) {
        map[albumId] = Album(
          id: albumId,
          name: albumId,
          artist: song.albumArtistId?.value ?? song.trackArtistId.value,
          songCount: 1,
          coverArtPath: song.coverArtPath,
        );
      } else {
        final existing = map[albumId]!;
        map[albumId] = Album(
          id: existing.id,
          name: existing.name,
          artist: existing.artist,
          songCount: existing.songCount + 1,
          coverArtPath: existing.coverArtPath ?? song.coverArtPath,
        );
      }
    }
    final list = map.values.toList();
    list.sort((a, b) {
      int res;
      switch (sortOption) {
        case AlbumSortOption.name:
          res = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          break;
        case AlbumSortOption.artist:
          res = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
          break;
        case AlbumSortOption.songCount:
          res = a.songCount.compareTo(b.songCount);
          break;
      }
      return isAscending ? res : -res;
    });
    yield Ok(list);
  }

  @override
  Stream<Result<List<Artist>, Failure>> watchAllArtists({
    ArtistSortOption sortOption = ArtistSortOption.name,
    bool isAscending = true,
  }) async* {
    final map = <String,
        ({
      String displayName,
      int songCount,
      Set<String> albums,
      int collabCount,
      String? coverArtPath
    })>{};
    for (final song in _songs) {
      if (song.isMissing) {
        continue;
      }
      final individuals = splitArtists(song.trackArtistId.value);
      final isCollab = individuals.length > 1;
      for (final artist in individuals) {
        final key = normalizeArtist(artist);
        if (key.isEmpty) {
          continue;
        }
        if (!map.containsKey(key)) {
          map[key] = (
            displayName: artist,
            songCount: 0,
            albums: <String>{},
            collabCount: 0,
            coverArtPath: null
          );
        }
        final entry = map[key]!;
        final updatedAlbums = entry.albums.toSet();
        if (song.albumId != null) {
          updatedAlbums.add(song.albumId!.value);
        }
        map[key] = (
          displayName: entry.displayName,
          songCount: entry.songCount + 1,
          albums: updatedAlbums,
          collabCount: entry.collabCount + (isCollab ? 1 : 0),
          coverArtPath: entry.coverArtPath ?? song.coverArtPath,
        );
      }
    }
    final list = map.values
        .map((e) => Artist(
              name: e.displayName,
              songCount: e.songCount,
              albumCount: e.albums.where((a) => a.isNotEmpty).length,
              collaborationCount: e.collabCount,
              coverArtPath: e.coverArtPath,
            ))
        .toList();
    list.sort((a, b) {
      int res;
      switch (sortOption) {
        case ArtistSortOption.name:
          res = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          break;
        case ArtistSortOption.songCount:
          res = a.songCount.compareTo(b.songCount);
          break;
        case ArtistSortOption.albumCount:
          res = a.albumCount.compareTo(b.albumCount);
          break;
      }
      return isAscending ? res : -res;
    });
    yield Ok(list);
  }

  @override
  Stream<Result<List<Genre>, Failure>> watchAllGenres() async* {
    final map = <String, int>{};
    for (final song in _songs) {
      if (song.isMissing) {
        continue;
      }
      for (final genre in song.genreNames) {
        map[genre] = (map[genre] ?? 0) + 1;
      }
    }
    final list =
        map.entries.map((e) => Genre(name: e.key, songCount: e.value)).toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    yield Ok(list);
  }

  @override
  Stream<Result<List<FolderSummary>, Failure>> watchAllFolders() async* {
    final map = <String, int>{};
    for (final song in _songs) {
      if (song.isMissing) {
        continue;
      }
      final dir = song.filePath.substring(0, song.filePath.lastIndexOf('/'));
      map[dir] = (map[dir] ?? 0) + 1;
    }
    final list = map.entries
        .map((e) => FolderSummary(
              path: e.key,
              name: e.key.split('/').last,
              songCount: e.value,
            ))
        .toList();
    list.sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
    yield Ok(list);
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByArtist(
      ArtistId artistId) async* {
    yield Ok(_songs
        .where((s) => !s.isMissing && s.trackArtistId == artistId)
        .toList());
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByAlbum(
      AlbumId albumId) async* {
    yield Ok(
        _songs.where((s) => !s.isMissing && s.albumId == albumId).toList());
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByFolder(
      String folderPath) async* {
    yield Ok(_songs
        .where((s) => !s.isMissing && s.filePath.startsWith(folderPath))
        .toList());
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByGenre(
    String genre, {
    required int offset,
    required int limit,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async* {
    if (limit <= 0 || offset < 0) {
      yield const Ok(<Song>[]);
      return;
    }
    final sorted = _songsForGenre(
      genre,
      sortOption: sortOption,
      isAscending: isAscending,
    );
    if (offset >= sorted.length) {
      yield const Ok(<Song>[]);
      return;
    }
    final end = (offset + limit).clamp(0, sorted.length);
    yield Ok(List.unmodifiable(sorted.sublist(offset, end)));
  }

  @override
  Stream<Result<int, Failure>> watchSongsCountByGenre(String genre) async* {
    yield Ok(_songsForGenre(genre).length);
  }

  @override
  Future<Result<List<Song>, Failure>> getSongsByGenre(
    String genre, {
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async {
    return Ok(List.unmodifiable(_songsForGenre(
      genre,
      sortOption: sortOption,
      isAscending: isAscending,
    )));
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByMultiArtist(
    String artistName, {
    MultiArtistRole role = MultiArtistRole.all,
    required int offset,
    required int limit,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async* {
    if (limit <= 0 || offset < 0) {
      yield const Ok(<Song>[]);
      return;
    }
    final sorted = _songsForMultiArtist(
      artistName,
      role: role,
      sortOption: sortOption,
      isAscending: isAscending,
    );
    if (offset >= sorted.length) {
      yield const Ok(<Song>[]);
      return;
    }
    final end = (offset + limit).clamp(0, sorted.length);
    yield Ok(List.unmodifiable(sorted.sublist(offset, end)));
  }

  @override
  Stream<Result<int, Failure>> watchSongsCountByMultiArtist(
    String artistName, {
    MultiArtistRole role = MultiArtistRole.all,
  }) async* {
    yield Ok(_songsForMultiArtist(artistName, role: role).length);
  }

  @override
  Future<Result<List<Song>, Failure>> getSongsByMultiArtist(
    String artistName, {
    MultiArtistRole role = MultiArtistRole.all,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async {
    return Ok(List.unmodifiable(_songsForMultiArtist(
      artistName,
      role: role,
      sortOption: sortOption,
      isAscending: isAscending,
    )));
  }
}

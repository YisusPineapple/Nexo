import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/app_preferences.dart';
import '../entities/library_aggregates.dart';
import '../entities/song.dart';
import '../entities/song_sort_option.dart';
import '../value_objects/album_id.dart';
import '../value_objects/artist_id.dart';
import '../value_objects/song_id.dart';

/// Filter role when querying multi-artist track credits.
enum MultiArtistRole {
  all,
  main,
  collaboration,
}

abstract interface class SongRepository {
  // --- Indexing & Refresh ---
  void setPerformanceProfile(PerformanceProfile profile);

  Future<Result<void, Failure>> indexDirectories(
    List<String> directoryPaths, {
    void Function(int current, int total)? onProgress,
  });

  Future<Result<void, Failure>> refresh({
    void Function(int current, int total)? onProgress,
    bool forceFullRescan = false,
  });

  /// Re-reads metadata for songs whose current row looks like a fallback
  /// value from a metadata read that failed or was never attempted (see
  /// T9, ARCHITECTURE.md §2.6).
  Future<Result<void, Failure>> refreshFallbackMetadata({
    void Function(int current, int total)? onProgress,
  });

  /// Cooperatively requests active background scan loops to stop before
  /// tearing down the database (e.g. during backup restore).
  Future<void> cancelBackgroundWork();

  /// Deletes cached cover art files on disk and clears cover persistence flags
  /// (`coverArtPath` and `hasNoCover`) in the catalog so covers can be
  /// re-extracted cleanly.
  Future<Result<void, Failure>> clearCoverArtCache();

  // --- One-Shot Reads (For Grouped Library, Playlist Import, Exports) ---
  Future<Result<List<Song>, Failure>> getAllSongs({
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  });

  Future<Result<Song, Failure>> getSongById(SongId id);

  Future<Result<List<Song>, Failure>> searchSongs(
    String query, {
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  });

  Future<Result<List<String>, Failure>> searchArtists(String query);

  Future<Result<List<String>, Failure>> searchAlbums(String query);

  Future<Result<void, Failure>> updateLyricOffset(SongId id, int offsetMs);

  // --- Reactive Streams (For UI Feeds) ---
  Stream<Result<List<Song>, Failure>> watchSongsWindow({
    required int offset,
    required int limit,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
    String query = '',
  });

  Stream<Result<int, Failure>> watchSongsCount({String query = ''});

  Stream<Result<List<(String, int)>, Failure>> watchAlphabeticalIndex({
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
    String query = '',
  });

  Stream<Result<List<Album>, Failure>> watchAllAlbums({
    AlbumSortOption sortOption = AlbumSortOption.name,
    bool isAscending = true,
  });

  Stream<Result<List<Artist>, Failure>> watchAllArtists({
    ArtistSortOption sortOption = ArtistSortOption.name,
    bool isAscending = true,
  });

  Stream<Result<List<Genre>, Failure>> watchAllGenres();

  Stream<Result<List<FolderSummary>, Failure>> watchAllFolders();

  Stream<Result<List<Song>, Failure>> watchSongsByArtist(ArtistId artistId);

  Stream<Result<List<Song>, Failure>> watchSongsByAlbum(AlbumId albumId);

  Stream<Result<List<Song>, Failure>> watchSongsByFolder(String folderPath);

  Stream<Result<List<Song>, Failure>> watchSongsByGenre(
    String genre, {
    required int offset,
    required int limit,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  });

  Stream<Result<int, Failure>> watchSongsCountByGenre(String genre);

  Future<Result<List<Song>, Failure>> getSongsByGenre(
    String genre, {
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  });

  Stream<Result<List<Song>, Failure>> watchSongsByMultiArtist(
    String artistName, {
    MultiArtistRole role = MultiArtistRole.all,
    required int offset,
    required int limit,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  });

  Stream<Result<int, Failure>> watchSongsCountByMultiArtist(
    String artistName, {
    MultiArtistRole role = MultiArtistRole.all,
  });

  Future<Result<List<Song>, Failure>> getSongsByMultiArtist(
    String artistName, {
    MultiArtistRole role = MultiArtistRole.all,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  });
}

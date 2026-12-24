import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/library_aggregates.dart';
import '../entities/song.dart';
import '../entities/song_sort_option.dart';
import '../repositories/song_repository.dart';
import 'use_case.dart';

export '../repositories/song_repository.dart' show MultiArtistRole;

typedef GetAllAlbumsParams = ({
  AlbumSortOption sortOption,
  bool isAscending,
});

final class WatchAllAlbumsUseCase
    implements StreamUseCase<List<Album>, GetAllAlbumsParams> {
  WatchAllAlbumsUseCase(this._repository);
  final SongRepository _repository;

  @override
  Stream<Result<List<Album>, Failure>> call(GetAllAlbumsParams params) {
    return _repository.watchAllAlbums(
      sortOption: params.sortOption,
      isAscending: params.isAscending,
    );
  }
}

typedef GetAllArtistsParams = ({
  ArtistSortOption sortOption,
  bool isAscending,
});

final class WatchAllArtistsUseCase
    implements StreamUseCase<List<Artist>, GetAllArtistsParams> {
  WatchAllArtistsUseCase(this._repository);
  final SongRepository _repository;

  @override
  Stream<Result<List<Artist>, Failure>> call(GetAllArtistsParams params) {
    return _repository.watchAllArtists(
      sortOption: params.sortOption,
      isAscending: params.isAscending,
    );
  }
}

final class WatchAllGenresUseCase
    implements StreamUseCase<List<Genre>, NoParams> {
  WatchAllGenresUseCase(this._repository);
  final SongRepository _repository;

  @override
  Stream<Result<List<Genre>, Failure>> call(NoParams params) {
    return _repository.watchAllGenres();
  }
}

final class WatchAllFoldersUseCase
    implements StreamUseCase<List<FolderSummary>, NoParams> {
  WatchAllFoldersUseCase(this._repository);
  final SongRepository _repository;

  @override
  Stream<Result<List<FolderSummary>, Failure>> call(NoParams params) {
    return _repository.watchAllFolders();
  }
}

typedef WatchSongsByGenreWindowParams = ({
  String genre,
  int offset,
  int limit,
  SongSortOption sortOption,
  bool isAscending,
});

final class WatchSongsByGenreWindowUseCase
    implements StreamUseCase<List<Song>, WatchSongsByGenreWindowParams> {
  WatchSongsByGenreWindowUseCase(this._repository);
  final SongRepository _repository;

  @override
  Stream<Result<List<Song>, Failure>> call(
    WatchSongsByGenreWindowParams params,
  ) {
    return _repository.watchSongsByGenre(
      params.genre,
      offset: params.offset,
      limit: params.limit,
      sortOption: params.sortOption,
      isAscending: params.isAscending,
    );
  }
}

final class WatchSongsCountByGenreUseCase
    implements StreamUseCase<int, String> {
  WatchSongsCountByGenreUseCase(this._repository);
  final SongRepository _repository;

  @override
  Stream<Result<int, Failure>> call(String genre) {
    return _repository.watchSongsCountByGenre(genre);
  }
}

typedef GetSongsByGenreParams = ({
  String genre,
  SongSortOption sortOption,
  bool isAscending,
});

final class GetSongsByGenreUseCase
    implements UseCase<List<Song>, GetSongsByGenreParams> {
  GetSongsByGenreUseCase(this._repository);
  final SongRepository _repository;

  @override
  Future<Result<List<Song>, Failure>> call(GetSongsByGenreParams params) {
    return _repository.getSongsByGenre(
      params.genre,
      sortOption: params.sortOption,
      isAscending: params.isAscending,
    );
  }
}

typedef WatchSongsByMultiArtistWindowParams = ({
  String artistName,
  MultiArtistRole role,
  int offset,
  int limit,
  SongSortOption sortOption,
  bool isAscending,
});

final class WatchSongsByMultiArtistWindowUseCase
    implements StreamUseCase<List<Song>, WatchSongsByMultiArtistWindowParams> {
  WatchSongsByMultiArtistWindowUseCase(this._repository);
  final SongRepository _repository;

  @override
  Stream<Result<List<Song>, Failure>> call(
    WatchSongsByMultiArtistWindowParams params,
  ) {
    return _repository.watchSongsByMultiArtist(
      params.artistName,
      role: params.role,
      offset: params.offset,
      limit: params.limit,
      sortOption: params.sortOption,
      isAscending: params.isAscending,
    );
  }
}

typedef WatchSongsCountByMultiArtistParams = ({
  String artistName,
  MultiArtistRole role,
});

final class WatchSongsCountByMultiArtistUseCase
    implements StreamUseCase<int, WatchSongsCountByMultiArtistParams> {
  WatchSongsCountByMultiArtistUseCase(this._repository);
  final SongRepository _repository;

  @override
  Stream<Result<int, Failure>> call(WatchSongsCountByMultiArtistParams params) {
    return _repository.watchSongsCountByMultiArtist(
      params.artistName,
      role: params.role,
    );
  }
}

typedef GetSongsByMultiArtistParams = ({
  String artistName,
  MultiArtistRole role,
  SongSortOption sortOption,
  bool isAscending,
});

final class GetSongsByMultiArtistUseCase
    implements UseCase<List<Song>, GetSongsByMultiArtistParams> {
  GetSongsByMultiArtistUseCase(this._repository);
  final SongRepository _repository;

  @override
  Future<Result<List<Song>, Failure>> call(GetSongsByMultiArtistParams params) {
    return _repository.getSongsByMultiArtist(
      params.artistName,
      role: params.role,
      sortOption: params.sortOption,
      isAscending: params.isAscending,
    );
  }
}

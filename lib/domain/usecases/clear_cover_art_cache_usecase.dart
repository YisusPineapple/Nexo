import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../repositories/song_repository.dart';
import 'use_case.dart';

/// Clears the cached cover art directory on disk and resets cover persistence
/// flags (`coverArtPath` and `hasNoCover`) in the song catalog so covers can be
/// re-extracted on the next pass.
final class ClearCoverArtCacheUseCase implements UseCase<void, NoParams> {
  ClearCoverArtCacheUseCase(this._songRepository);

  final SongRepository _songRepository;

  @override
  Future<Result<void, Failure>> call(NoParams params) {
    return _songRepository.clearCoverArtCache();
  }
}

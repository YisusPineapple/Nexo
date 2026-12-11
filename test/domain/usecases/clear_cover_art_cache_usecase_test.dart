import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/domain/usecases/clear_cover_art_cache_usecase.dart';
import 'package:nexo/domain/usecases/use_case.dart';

import '../repositories/fakes/fake_song_repository.dart';

void main() {
  group('ClearCoverArtCacheUseCase', () {
    test('delegates to the repository clearCoverArtCache', () async {
      final repo = FakeSongRepository();
      final useCase = ClearCoverArtCacheUseCase(repo);

      final result = await useCase.call(const NoParams());

      expect(result.isOk, isTrue);
      expect(repo.clearCoverArtCacheCallCount, 1);
    });

    test('propagates a failure surfaced by the repository', () async {
      final repo = FakeSongRepository()..failIndexing = true;
      final useCase = ClearCoverArtCacheUseCase(repo);

      final result = await useCase.call(const NoParams());

      expect(result.isErr, isTrue);
      expect(repo.clearCoverArtCacheCallCount, 1);
    });
  });
}

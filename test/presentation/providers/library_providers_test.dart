import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/presentation/providers/library_providers.dart';
import 'package:nexo/presentation/providers/repository_providers.dart';
import 'package:nexo/presentation/providers/settings_providers.dart';

import '../../domain/repositories/fakes/fake_song_repository.dart';

final class _ControlledSongRepository extends FakeSongRepository {
  Completer<Result<void, Failure>>? refreshCompleter;
  int refreshCallCount = 0;

  @override
  Future<Result<void, Failure>> refresh({
    void Function(int current, int total)? onProgress,
  }) async {
    refreshCallCount++;
    final completer = refreshCompleter;
    if (completer != null) {
      return completer.future;
    }
    return super.refresh(onProgress: onProgress);
  }
}

void main() {
  group('IndexDirectoriesController', () {
    test('sets AsyncError on refresh failure and clearError resets state',
        () async {
      final repo = _ControlledSongRepository()..failIndexing = true;
      final container = ProviderContainer(
        overrides: [songRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(indexDirectoriesControllerProvider.future);
      final notifier =
          container.read(indexDirectoriesControllerProvider.notifier);

      await notifier.refreshLibrary();

      final errorState = container.read(indexDirectoriesControllerProvider);
      expect(errorState.hasError, isTrue);
      expect(errorState.error, isA<UnexpectedFailure>());
      expect((errorState.error as Failure).message, 'Fake refresh failure.');

      notifier.clearError();

      final cleared = container.read(indexDirectoriesControllerProvider);
      expect(cleared.hasError, isFalse);
      expect(cleared.valueOrNull, isNull);
    });

    test('retry repeats the last failed operation (indexDirectory or refresh)',
        () async {
      final repo = _ControlledSongRepository()..failIndexing = true;
      final container = ProviderContainer(
        overrides: [songRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(indexDirectoriesControllerProvider.future);
      final notifier =
          container.read(indexDirectoriesControllerProvider.notifier);

      await notifier.indexDirectory('/music/rock');
      expect(
          container.read(indexDirectoriesControllerProvider).hasError, isTrue);
      expect(repo.indexDirectoriesCallCount, 1);

      repo.failIndexing = false;
      await notifier.retry();
      expect(
        container.read(indexDirectoriesControllerProvider).hasError,
        isFalse,
      );
      expect(repo.indexDirectoriesCallCount, 2);

      repo.failIndexing = true;
      await notifier.refreshLibrary();
      expect(
          container.read(indexDirectoriesControllerProvider).hasError, isTrue);
      expect(repo.refreshCallCount, 1);

      repo.failIndexing = false;
      await notifier.retry();
      expect(
        container.read(indexDirectoriesControllerProvider).hasError,
        isFalse,
      );
      expect(repo.refreshCallCount, 2);
      expect(repo.indexDirectoriesCallCount, 2);
    });

    test('ignores concurrent refreshLibrary calls while a scan is active',
        () async {
      final repo = _ControlledSongRepository()
        ..refreshCompleter = Completer<Result<void, Failure>>();
      final container = ProviderContainer(
        overrides: [songRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(indexDirectoriesControllerProvider.future);
      final notifier =
          container.read(indexDirectoriesControllerProvider.notifier);

      final first = notifier.refreshLibrary();
      expect(notifier.isRunning, isTrue);
      expect(
        container.read(indexDirectoriesControllerProvider).valueOrNull,
        (current: 0, total: 0),
      );

      await notifier.refreshLibrary();
      expect(repo.refreshCallCount, 1);
      expect(notifier.isRunning, isTrue);

      repo.refreshCompleter!.complete(const Ok(null));
      await first;

      expect(notifier.isRunning, isFalse);
      expect(
        container.read(indexDirectoriesControllerProvider).hasError,
        isFalse,
      );
    });
  });

  group('SettingsController.forceLibraryRefresh', () {
    test('returns failure message when scan fails and null when it succeeds',
        () async {
      final repo = _ControlledSongRepository()..failIndexing = true;
      final container = ProviderContainer(
        overrides: [songRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(indexDirectoriesControllerProvider.future);

      final errMsg = await container
          .read(settingsControllerProvider)
          .forceLibraryRefresh();
      expect(errMsg, 'Fake refresh failure.');

      repo.failIndexing = false;
      final okMsg = await container
          .read(settingsControllerProvider)
          .forceLibraryRefresh();
      expect(okMsg, isNull);
    });

    test('returns in-progress message without interrupting active scan',
        () async {
      final repo = _ControlledSongRepository()
        ..refreshCompleter = Completer<Result<void, Failure>>();
      final container = ProviderContainer(
        overrides: [songRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(indexDirectoriesControllerProvider.future);
      final notifier =
          container.read(indexDirectoriesControllerProvider.notifier);

      final activeScan = notifier.refreshLibrary();
      final guardMsg = await container
          .read(settingsControllerProvider)
          .forceLibraryRefresh();

      expect(guardMsg, 'A scan is already in progress. Please wait.');
      expect(repo.refreshCallCount, 1);

      repo.refreshCompleter!.complete(const Ok(null));
      await activeScan;
    });
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/data/audio/nexo_audio_handler.dart';
import 'package:nexo/domain/entities/backup_progress.dart';
import 'package:nexo/domain/repositories/backup_repository.dart';
import 'package:nexo/presentation/providers/backup_providers.dart';
import 'package:nexo/presentation/providers/playback_providers.dart';
import 'package:nexo/presentation/providers/repository_providers.dart';

import '../../domain/repositories/fakes/fake_audio_player_repository.dart';
import '../../domain/repositories/fakes/fake_playback_repository.dart';
import '../../domain/repositories/fakes/fake_song_repository.dart';

final class _SpyBackupRepository implements BackupRepository {
  bool? lastIncludeCovers;
  String? lastDestinationDirectory;
  String? lastRestoreZipPath;
  BackupProgressCallback? lastOnProgress;
  Result<String, Failure> createResult = const Ok('/tmp/backup.zip');
  Result<void, Failure> restoreResult = const Ok(null);

  @override
  Future<Result<String, Failure>> createBackup({
    bool includeCovers = false,
    String? destinationDirectory,
    BackupProgressCallback? onProgress,
  }) async {
    lastIncludeCovers = includeCovers;
    lastDestinationDirectory = destinationDirectory;
    lastOnProgress = onProgress;
    onProgress?.call(
      const BackupProgress(stage: BackupStage.preparingSnapshot),
    );
    return createResult;
  }

  @override
  Future<Result<void, Failure>> restoreBackup(
    String zipPath, {
    BackupProgressCallback? onProgress,
  }) async {
    lastRestoreZipPath = zipPath;
    lastOnProgress = onProgress;
    onProgress?.call(
      const BackupProgress(stage: BackupStage.readingArchive),
    );
    return restoreResult;
  }
}

final class _SpySongRepository extends FakeSongRepository {
  int cancelCalls = 0;

  @override
  Future<void> cancelBackgroundWork() async {
    cancelCalls++;
  }
}

final class _SpyAudioPlayerRepository extends FakeAudioPlayerRepository {
  int stopCalls = 0;

  @override
  Future<Result<void, Failure>> stop() async {
    stopCalls++;
    return super.stop();
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('BackupController', () {
    test(
        'createBackup forwards onProgress and propagates Err(Failure) message '
        'without swallowing it', () async {
      final backupRepo = _SpyBackupRepository()
        ..createResult = const Err(UnexpectedFailure('snapshot failed'));
      final container = ProviderContainer(
        overrides: [
          backupRepositoryProvider.overrideWithValue(backupRepo),
        ],
      );
      addTearDown(container.dispose);

      final events = <BackupProgress>[];
      final result =
          await container.read(backupControllerProvider).createBackup(
                includeCovers: true,
                destinationDirectory: '/tmp/out',
                onProgress: events.add,
              );

      expect(backupRepo.lastIncludeCovers, isTrue);
      expect(backupRepo.lastDestinationDirectory, '/tmp/out');
      expect(events, const [
        BackupProgress(stage: BackupStage.preparingSnapshot),
      ]);
      expect(result.isErr, isTrue);
      expect(
        result.when(ok: (_) => null, err: (e) => e.message),
        'snapshot failed',
      );
    });

    test(
        'restoreBackup stops playback, cancels background song work, '
        'forwards onProgress, and forwards BackupRestoreFailure', () async {
      final backupRepo = _SpyBackupRepository()
        ..restoreResult = const Err(
          BackupRestoreFailure(
            'rolled back; restart needed',
            requiresRestart: true,
          ),
        );
      final songRepo = _SpySongRepository();
      final audioRepo = _SpyAudioPlayerRepository();
      final playbackRepo = FakePlaybackRepository();
      final handler = NexoAudioHandler();

      final container = ProviderContainer(
        overrides: [
          backupRepositoryProvider.overrideWithValue(backupRepo),
          songRepositoryProvider.overrideWithValue(songRepo),
          audioPlayerRepositoryProvider.overrideWithValue(audioRepo),
          playbackRepositoryProvider.overrideWithValue(playbackRepo),
          audioHandlerProvider.overrideWithValue(handler),
        ],
      );

      try {
        await container.read(playbackControllerProvider.future);

        final events = <BackupProgress>[];
        final result = await container
            .read(backupControllerProvider)
            .restoreBackup('/tmp/nexo.zip', onProgress: events.add);

        expect(audioRepo.stopCalls, 1);
        expect(songRepo.cancelCalls, 1);
        expect(backupRepo.lastRestoreZipPath, '/tmp/nexo.zip');
        expect(events, const [
          BackupProgress(stage: BackupStage.readingArchive),
        ]);

        final failure = result.when(ok: (_) => null, err: (e) => e);
        expect(failure, isA<BackupRestoreFailure>());
        expect((failure as BackupRestoreFailure).requiresRestart, isTrue);
      } finally {
        container.dispose();
        try {
          await handler.dispose();
        } catch (_) {}
      }
    });
  });
}

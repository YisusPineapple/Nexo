import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/domain/entities/backup_progress.dart';
import 'package:nexo/domain/repositories/backup_repository.dart';
import 'package:nexo/domain/usecases/backup_usecases.dart';

final class _FakeBackupRepository implements BackupRepository {
  bool? lastIncludeCovers;
  String? lastDestinationDirectory;
  String? lastRestoreZipPath;
  BackupProgressCallback? lastOnProgress;

  Result<String, Failure> createResult = const Ok('/tmp/nexo_backup.zip');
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
      const BackupProgress(
        stage: BackupStage.archiving,
        completed: 1,
        total: 1,
      ),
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
      const BackupProgress(
        stage: BackupStage.validatingDatabase,
      ),
    );
    return restoreResult;
  }
}

void main() {
  group('CreateBackupUseCase', () {
    test(
        'delegates includeCovers, destinationDirectory, and onProgress and '
        'returns Ok', () async {
      final repo = _FakeBackupRepository();
      final useCase = CreateBackupUseCase(repo);
      final events = <BackupProgress>[];

      final result = await useCase.call((
        includeCovers: true,
        destinationDirectory: '/tmp/backups',
        onProgress: events.add,
      ));

      expect(result, const Ok<String, Failure>('/tmp/nexo_backup.zip'));
      expect(repo.lastIncludeCovers, isTrue);
      expect(repo.lastDestinationDirectory, '/tmp/backups');
      expect(repo.lastOnProgress, isNotNull);
      expect(events, const [
        BackupProgress(
          stage: BackupStage.archiving,
          completed: 1,
          total: 1,
        ),
      ]);
    });

    test('propagates repository failure', () async {
      final repo = _FakeBackupRepository()
        ..createResult = const Err(UnexpectedFailure('disk full'));
      final useCase = CreateBackupUseCase(repo);

      final result = await useCase.call((
        includeCovers: false,
        destinationDirectory: null,
        onProgress: null,
      ));

      expect(result.isErr, isTrue);
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });
  });

  group('RestoreBackupUseCase', () {
    test('delegates zipPath and onProgress to repository and returns Ok',
        () async {
      final repo = _FakeBackupRepository();
      final useCase = RestoreBackupUseCase(repo);
      final events = <BackupProgress>[];

      final result = await useCase.call((
        zipPath: '/tmp/backup.zip',
        onProgress: events.add,
      ));

      expect(result.isOk, isTrue);
      expect(repo.lastRestoreZipPath, '/tmp/backup.zip');
      expect(repo.lastOnProgress, isNotNull);
      expect(events, const [
        BackupProgress(stage: BackupStage.validatingDatabase),
      ]);
    });

    test('propagates BackupRestoreFailure with requiresRestart', () async {
      final repo = _FakeBackupRepository()
        ..restoreResult = const Err(
          BackupRestoreFailure(
            'rolled back on disk',
            requiresRestart: true,
          ),
        );
      final useCase = RestoreBackupUseCase(repo);

      final result = await useCase.call((
        zipPath: '/tmp/bad.zip',
        onProgress: null,
      ));

      expect(result.isErr, isTrue);
      final failure = result.when(ok: (_) => null, err: (e) => e);
      expect(failure, isA<BackupRestoreFailure>());
      expect((failure as BackupRestoreFailure).requiresRestart, isTrue);
    });
  });
}

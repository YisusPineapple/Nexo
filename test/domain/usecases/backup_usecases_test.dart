import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/core/utils/result.dart';
import 'package:nexo/domain/repositories/backup_repository.dart';
import 'package:nexo/domain/usecases/backup_usecases.dart';

final class _FakeBackupRepository implements BackupRepository {
  bool? lastIncludeCovers;
  String? lastDestinationDirectory;
  String? lastRestoreZipPath;

  Result<String, Failure> createResult = const Ok('/tmp/nexo_backup.zip');
  Result<void, Failure> restoreResult = const Ok(null);

  @override
  Future<Result<String, Failure>> createBackup({
    bool includeCovers = false,
    String? destinationDirectory,
  }) async {
    lastIncludeCovers = includeCovers;
    lastDestinationDirectory = destinationDirectory;
    return createResult;
  }

  @override
  Future<Result<void, Failure>> restoreBackup(String zipPath) async {
    lastRestoreZipPath = zipPath;
    return restoreResult;
  }
}

void main() {
  group('CreateBackupUseCase', () {
    test('delegates includeCovers and destinationDirectory and returns Ok',
        () async {
      final repo = _FakeBackupRepository();
      final useCase = CreateBackupUseCase(repo);

      final result = await useCase.call((
        includeCovers: true,
        destinationDirectory: '/tmp/backups',
      ));

      expect(result, const Ok<String, Failure>('/tmp/nexo_backup.zip'));
      expect(repo.lastIncludeCovers, isTrue);
      expect(repo.lastDestinationDirectory, '/tmp/backups');
    });

    test('propagates repository failure', () async {
      final repo = _FakeBackupRepository()
        ..createResult = const Err(UnexpectedFailure('disk full'));
      final useCase = CreateBackupUseCase(repo);

      final result = await useCase.call((
        includeCovers: false,
        destinationDirectory: null,
      ));

      expect(result.isErr, isTrue);
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });
  });

  group('RestoreBackupUseCase', () {
    test('delegates zipPath to repository and returns Ok', () async {
      final repo = _FakeBackupRepository();
      final useCase = RestoreBackupUseCase(repo);

      final result = await useCase.call('/tmp/backup.zip');

      expect(result.isOk, isTrue);
      expect(repo.lastRestoreZipPath, '/tmp/backup.zip');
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

      final result = await useCase.call('/tmp/bad.zip');

      expect(result.isErr, isTrue);
      final failure = result.when(ok: (_) => null, err: (e) => e);
      expect(failure, isA<BackupRestoreFailure>());
      expect((failure as BackupRestoreFailure).requiresRestart, isTrue);
    });
  });
}

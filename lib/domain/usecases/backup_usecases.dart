import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/backup_progress.dart';
import '../repositories/backup_repository.dart';
import 'use_case.dart';

typedef BackupParams = ({
  bool includeCovers,
  String? destinationDirectory,
  BackupProgressCallback? onProgress,
});

typedef RestoreBackupParams = ({
  String zipPath,
  BackupProgressCallback? onProgress,
});

final class CreateBackupUseCase implements UseCase<String, BackupParams> {
  CreateBackupUseCase(this._repository);
  final BackupRepository _repository;

  @override
  Future<Result<String, Failure>> call(BackupParams params) {
    return _repository.createBackup(
      includeCovers: params.includeCovers,
      destinationDirectory: params.destinationDirectory,
      onProgress: params.onProgress,
    );
  }
}

final class RestoreBackupUseCase implements UseCase<void, RestoreBackupParams> {
  RestoreBackupUseCase(this._repository);
  final BackupRepository _repository;

  @override
  Future<Result<void, Failure>> call(RestoreBackupParams params) {
    return _repository.restoreBackup(
      params.zipPath,
      onProgress: params.onProgress,
    );
  }
}

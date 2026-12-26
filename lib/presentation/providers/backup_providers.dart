import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/backup_progress.dart';
import '../../domain/usecases/backup_usecases.dart';
import 'playback_providers.dart';
import 'repository_providers.dart';

final backupControllerProvider = Provider<BackupController>((ref) {
  return BackupController(ref);
});

class BackupController {
  BackupController(this._ref);
  final Ref _ref;

  Future<Result<String, Failure>> createBackup({
    bool includeCovers = false,
    String? destinationDirectory,
    BackupProgressCallback? onProgress,
  }) async {
    final useCase = CreateBackupUseCase(_ref.read(backupRepositoryProvider));
    return useCase.call((
      includeCovers: includeCovers,
      destinationDirectory: destinationDirectory,
      onProgress: onProgress,
    ));
  }

  Future<Result<void, Failure>> restoreBackup(
    String zipPath, {
    BackupProgressCallback? onProgress,
  }) async {
    await _ref.read(playbackControllerProvider.notifier).stop();
    await _ref.read(songRepositoryProvider).cancelBackgroundWork();
    final useCase = RestoreBackupUseCase(_ref.read(backupRepositoryProvider));
    return useCase.call((
      zipPath: zipPath,
      onProgress: onProgress,
    ));
  }
}

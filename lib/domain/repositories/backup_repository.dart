import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/backup_progress.dart';

abstract interface class BackupRepository {
  /// Creates a local backup archive containing `nexo.sqlite` (library,
  /// playlists, queues, playback history, preferences) and, when
  /// [includeCovers] is true, the cached cover art files.
  Future<Result<String, Failure>> createBackup({
    bool includeCovers = false,
    String? destinationDirectory,
    BackupProgressCallback? onProgress,
  });

  /// Validates and restores a backup archive produced by [createBackup].
  Future<Result<void, Failure>> restoreBackup(
    String zipPath, {
    BackupProgressCallback? onProgress,
  });
}

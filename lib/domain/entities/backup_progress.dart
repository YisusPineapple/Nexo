enum BackupStage {
  preparingSnapshot,
  archiving,
  finalizingArchive,
  readingArchive,
  extracting,
  validatingDatabase,
  applyingBackup,
}

final class BackupProgress {
  const BackupProgress({
    required this.stage,
    this.completed = 0,
    this.total = 0,
  });

  final BackupStage stage;
  final int completed;
  final int total;

  /// Normalized completion ratio (`0.0..1.0`), or `null` when the stage is
  /// indeterminate ([total] <= 0).
  double? get fraction {
    if (total <= 0) {
      return null;
    }
    return (completed / total).clamp(0.0, 1.0);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BackupProgress &&
          other.stage == stage &&
          other.completed == completed &&
          other.total == total);

  @override
  int get hashCode => Object.hash(stage, completed, total);

  @override
  String toString() =>
      'BackupProgress(stage: $stage, completed: $completed, total: $total)';
}

typedef BackupProgressCallback = void Function(BackupProgress progress);

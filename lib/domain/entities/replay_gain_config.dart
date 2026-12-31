import 'dart:math' as math;

enum ReplayGainMode {
  off,
  track,
  album,
}

final class ReplayGainConfig {
  const ReplayGainConfig({
    this.mode = ReplayGainMode.track,
    this.preAmpDb = 0.0,
    this.preventClipping = true,
  });

  static const double targetDb = -14.0;
  static const double minPreAmpDb = -12.0;
  static const double maxPreAmpDb = 12.0;
  static const double maxUnclippedLinearGain = 1.0;
  static const double maxBoostedLinearGain = 1.5;

  static const ReplayGainConfig defaults = ReplayGainConfig();

  final ReplayGainMode mode;
  final double preAmpDb;
  final bool preventClipping;

  ReplayGainConfig copyWith({
    ReplayGainMode? mode,
    double? preAmpDb,
    bool? preventClipping,
  }) {
    return ReplayGainConfig(
      mode: mode ?? this.mode,
      preAmpDb: (preAmpDb ?? this.preAmpDb).clamp(minPreAmpDb, maxPreAmpDb),
      preventClipping: preventClipping ?? this.preventClipping,
    );
  }

  /// Computes the linear ReplayGain multiplier for a track.
  ///
  /// When [mode] is [ReplayGainMode.off], returns `1.0`.
  /// When [preventClipping] is `true`, clamps output to `1.0`.
  double computeGainFactor({
    required double? trackGainDb,
    required double? albumGainDb,
    double maxLinearGain = maxBoostedLinearGain,
  }) {
    if (mode == ReplayGainMode.off) {
      return 1.0;
    }

    final double? tagDb = switch (mode) {
      ReplayGainMode.off => null,
      ReplayGainMode.track => trackGainDb ?? albumGainDb,
      ReplayGainMode.album => albumGainDb ?? trackGainDb,
    };

    final double baseDb = tagDb != null ? (tagDb - targetDb) : 0.0;
    final double totalDb = baseDb + preAmpDb.clamp(minPreAmpDb, maxPreAmpDb);
    final double ceiling =
        preventClipping ? maxUnclippedLinearGain : maxLinearGain;

    return math.pow(10.0, totalDb / 20.0).toDouble().clamp(0.0, ceiling);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReplayGainConfig &&
          other.mode == mode &&
          (other.preAmpDb - preAmpDb).abs() < 0.001 &&
          other.preventClipping == preventClipping);

  @override
  int get hashCode =>
      Object.hash(mode, preAmpDb.toStringAsFixed(2), preventClipping);
}

import 'crossfade_config.dart';
import 'playback_speed.dart';
import 'replay_gain_config.dart';

/// Engine-wide playback configuration — as opposed to PlaybackQueue,
/// which holds PER-QUEUE state (song order, current index, repeat
/// mode).
final class PlaybackSettings {
  const PlaybackSettings({
    required this.crossfade,
    required this.speed,
    this.replayGain = ReplayGainConfig.defaults,
    this.volume = 1.0,
    this.fineVolumeControl = false,
    this.loudVolumeWarningPercent = 0,
  });

  static const double minVolume = 0.0;
  static const double maxVolume = 1.0;
  static const List<int> loudWarningOptions = [0, 60, 70, 80, 90];

  final CrossfadeConfig crossfade;
  final PlaybackSpeed speed;
  final ReplayGainConfig replayGain;
  final double volume;
  final bool fineVolumeControl;

  /// `0` disables loud-volume confirmation. Supported thresholds: 60/70/80/90.
  final int loudVolumeWarningPercent;

  /// What a fresh install / first launch starts with.
  static const PlaybackSettings defaults = PlaybackSettings(
    crossfade: CrossfadeConfig.disabled,
    speed: PlaybackSpeed.normal,
    replayGain: ReplayGainConfig.defaults,
    volume: 1.0,
    fineVolumeControl: false,
    loudVolumeWarningPercent: 0,
  );

  PlaybackSettings copyWith({
    CrossfadeConfig? crossfade,
    PlaybackSpeed? speed,
    ReplayGainConfig? replayGain,
    double? volume,
    bool? fineVolumeControl,
    int? loudVolumeWarningPercent,
  }) {
    return PlaybackSettings(
      crossfade: crossfade ?? this.crossfade,
      speed: speed ?? this.speed,
      replayGain: replayGain ?? this.replayGain,
      volume: (volume ?? this.volume).clamp(minVolume, maxVolume),
      fineVolumeControl: fineVolumeControl ?? this.fineVolumeControl,
      loudVolumeWarningPercent:
          loudVolumeWarningPercent ?? this.loudVolumeWarningPercent,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackSettings &&
          other.crossfade == crossfade &&
          other.speed == speed &&
          other.replayGain == replayGain &&
          (other.volume - volume).abs() < 0.001 &&
          other.fineVolumeControl == fineVolumeControl &&
          other.loudVolumeWarningPercent == loudVolumeWarningPercent);

  @override
  int get hashCode => Object.hash(
        crossfade,
        speed,
        replayGain,
        volume.toStringAsFixed(3),
        fineVolumeControl,
        loudVolumeWarningPercent,
      );
}

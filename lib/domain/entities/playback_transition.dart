final class PlaybackTransitionState {
  const PlaybackTransitionState({
    required this.isCrossfading,
    this.incomingTitle,
    this.isPaused = false,
    this.progress = 0.0,
    this.remainingDuration = Duration.zero,
  });

  static const PlaybackTransitionState idle = PlaybackTransitionState(
    isCrossfading: false,
  );

  final bool isCrossfading;
  final String? incomingTitle;
  final bool isPaused;
  final double progress; // 0.0 to 1.0
  final Duration remainingDuration;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackTransitionState &&
          other.isCrossfading == isCrossfading &&
          other.incomingTitle == incomingTitle &&
          other.isPaused == isPaused &&
          (other.progress - progress).abs() < 0.001 &&
          other.remainingDuration == remainingDuration);

  @override
  int get hashCode => Object.hash(
        isCrossfading,
        incomingTitle,
        isPaused,
        progress.toStringAsFixed(3),
        remainingDuration,
      );
}

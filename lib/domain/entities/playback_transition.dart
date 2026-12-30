final class PlaybackTransitionState {
  const PlaybackTransitionState({
    required this.isCrossfading,
    this.incomingTitle,
    this.isPaused = false,
  });

  static const PlaybackTransitionState idle = PlaybackTransitionState(
    isCrossfading: false,
  );

  final bool isCrossfading;
  final String? incomingTitle;
  final bool isPaused;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackTransitionState &&
          other.isCrossfading == isCrossfading &&
          other.incomingTitle == incomingTitle &&
          other.isPaused == isPaused);

  @override
  int get hashCode => Object.hash(isCrossfading, incomingTitle, isPaused);
}

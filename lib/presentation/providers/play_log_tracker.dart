import 'dart:math' as math;

import '../../domain/value_objects/song_id.dart';

/// Pure, timer-free tracker that decides when a song play should be recorded
/// in Nexo's offline listening history (`For You`).
///
/// Accumulates only forward playback deltas within [_maxTickDelta] while
/// playing, so seeking straight to the end of a track does not trigger a false
/// play count.
class PlayLogTracker {
  static const Duration minDurationForPartialThreshold = Duration(seconds: 30);
  static const Duration _maxTickDelta = Duration(seconds: 3);
  static const Duration _restartJumpThreshold = Duration(seconds: 5);
  static const Duration _restartTargetWindow = Duration(seconds: 5);

  SongId? _currentSongId;
  Duration? _currentDuration;
  Duration? _lastPosition;
  int _accumulatedListenMs = 0;
  bool _hasLoggedCurrentPlay = false;

  void reset() {
    _currentSongId = null;
    _currentDuration = null;
    _lastPosition = null;
    _accumulatedListenMs = 0;
    _hasLoggedCurrentPlay = false;
  }

  /// Evaluates a position update and returns the [SongId] to log when the
  /// configured [thresholdPercent] (1..100, `100` = completion only) or
  /// [maxCapSeconds] (0..300, `0` = no cap) is reached, or `null` otherwise.
  SongId? onPosition(
    Duration position, {
    required bool isPlaying,
    required int thresholdPercent,
    required int maxCapSeconds,
    required Duration? duration,
    required SongId? songId,
  }) {
    if (songId == null) {
      reset();
      return null;
    }

    if (songId != _currentSongId) {
      _currentSongId = songId;
      _currentDuration = duration;
      _lastPosition = position;
      _accumulatedListenMs = 0;
      _hasLoggedCurrentPlay = false;
      return null;
    }

    if (duration != null && duration > Duration.zero) {
      _currentDuration = duration;
    }

    final previous = _lastPosition;
    _lastPosition = position;

    if (previous != null && position < previous) {
      // Treat a jump back near the start of the same track as a fresh listen
      // (e.g. RepeatMode.one looping or user restarting the track).
      if ((previous - position) >= _restartJumpThreshold &&
          position <= _restartTargetWindow) {
        _accumulatedListenMs = 0;
        _hasLoggedCurrentPlay = false;
      }
      return null;
    }

    if (!isPlaying ||
        _hasLoggedCurrentPlay ||
        thresholdPercent >= 100 ||
        previous == null) {
      return null;
    }

    final delta = position - previous;
    if (delta <= Duration.zero || delta > _maxTickDelta) {
      return null;
    }

    _accumulatedListenMs += delta.inMilliseconds;

    final requiredMs = _requiredListenMs(
      _currentDuration,
      thresholdPercent,
      maxCapSeconds,
    );
    if (requiredMs != null && _accumulatedListenMs >= requiredMs) {
      _hasLoggedCurrentPlay = true;
      return songId;
    }

    return null;
  }

  /// Handles natural track completion. Logs the track if it was not already
  /// logged by a partial threshold during this listen, then resets so a
  /// subsequent replay counts again.
  SongId? onCompleted({required SongId? songId}) {
    if (songId == null) {
      reset();
      return null;
    }

    final alreadyLogged =
        songId == _currentSongId ? _hasLoggedCurrentPlay : false;

    _currentSongId = songId;
    _lastPosition = null;
    _accumulatedListenMs = 0;
    _hasLoggedCurrentPlay = false;

    return alreadyLogged ? null : songId;
  }

  int? _requiredListenMs(
    Duration? duration,
    int thresholdPercent,
    int maxCapSeconds,
  ) {
    if (duration == null ||
        duration < minDurationForPartialThreshold ||
        thresholdPercent >= 100) {
      return null;
    }
    final clampedPercent = thresholdPercent.clamp(1, 99);
    final percentMs =
        (duration.inMilliseconds * (clampedPercent / 100.0)).round();
    if (maxCapSeconds > 0) {
      return math.min(
        percentMs,
        Duration(seconds: maxCapSeconds).inMilliseconds,
      );
    }
    return percentMs;
  }
}

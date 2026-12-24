import 'package:flutter_test/flutter_test.dart';

import 'package:nexo/domain/entities/app_preferences.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:nexo/presentation/providers/play_log_tracker.dart';

void main() {
  group('PlayLogTracker', () {
    late PlayLogTracker tracker;

    setUp(() {
      tracker = PlayLogTracker();
    });

    test(
        'quarter (25% default) logs at 25% and does not double-log on complete',
        () {
      const songId = SongId(1);
      const duration = Duration(seconds: 200); // 25% = 50s

      for (var sec = 0; sec <= 49; sec++) {
        final logged = tracker.onPosition(
          Duration(seconds: sec),
          isPlaying: true,
          threshold: PlayLogThreshold.quarter,
          duration: duration,
          songId: songId,
        );
        expect(logged, isNull);
      }

      final atThreshold = tracker.onPosition(
        const Duration(seconds: 50),
        isPlaying: true,
        threshold: PlayLogThreshold.quarter,
        duration: duration,
        songId: songId,
      );
      expect(atThreshold, songId);

      expect(
        tracker.onPosition(
          const Duration(seconds: 120),
          isPlaying: true,
          threshold: PlayLogThreshold.quarter,
          duration: duration,
          songId: songId,
        ),
        isNull,
      );
      expect(tracker.onCompleted(songId: songId), isNull);
    });

    test('half logs at 50% or 4 minutes, whichever comes first', () {
      const shortSong = SongId(2);
      const shortDuration = Duration(seconds: 200); // 50% = 100s

      for (var sec = 0; sec <= 99; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            threshold: PlayLogThreshold.half,
            duration: shortDuration,
            songId: shortSong,
          ),
          isNull,
        );
      }
      expect(
        tracker.onPosition(
          const Duration(seconds: 100),
          isPlaying: true,
          threshold: PlayLogThreshold.half,
          duration: shortDuration,
          songId: shortSong,
        ),
        shortSong,
      );
      expect(tracker.onCompleted(songId: shortSong), isNull);

      tracker.reset();
      const longSong = SongId(3);
      const longDuration = Duration(minutes: 10); // 50% = 5m, cap = 4m (240s)

      for (var sec = 0; sec <= 239; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            threshold: PlayLogThreshold.half,
            duration: longDuration,
            songId: longSong,
          ),
          isNull,
        );
      }
      expect(
        tracker.onPosition(
          const Duration(seconds: 240),
          isPlaying: true,
          threshold: PlayLogThreshold.half,
          duration: longDuration,
          songId: longSong,
        ),
        longSong,
      );
      expect(tracker.onCompleted(songId: longSong), isNull);
    });

    test('completion logs only when track finishes', () {
      const songId = SongId(4);
      const duration = Duration(seconds: 180);

      for (var sec = 0; sec <= 179; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            threshold: PlayLogThreshold.completion,
            duration: duration,
            songId: songId,
          ),
          isNull,
        );
      }

      expect(tracker.onCompleted(songId: songId), songId);
    });

    test('tracks under 30 seconds only log on natural completion', () {
      const songId = SongId(5);
      const duration = Duration(seconds: 20);

      for (var sec = 0; sec <= 19; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            threshold: PlayLogThreshold.quarter,
            duration: duration,
            songId: songId,
          ),
          isNull,
        );
      }

      expect(tracker.onCompleted(songId: songId), songId);
    });

    test('seeking straight to near the end does not trigger false play log',
        () {
      const songId = SongId(6);
      const duration = Duration(seconds: 200);

      for (var sec = 0; sec <= 5; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            threshold: PlayLogThreshold.quarter,
            duration: duration,
            songId: songId,
          ),
          isNull,
        );
      }

      // Large forward seek jump should be ignored.
      expect(
        tracker.onPosition(
          const Duration(seconds: 190),
          isPlaying: true,
          threshold: PlayLogThreshold.quarter,
          duration: duration,
          songId: songId,
        ),
        isNull,
      );
    });

    test('paused ticks do not accumulate and replays/loops count again', () {
      const songId = SongId(7);
      const duration = Duration(seconds: 100); // 25% = 25s

      expect(
        tracker.onPosition(
          Duration.zero,
          isPlaying: true,
          threshold: PlayLogThreshold.quarter,
          duration: duration,
          songId: songId,
        ),
        isNull,
      );

      for (var sec = 1; sec <= 30; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: false,
            threshold: PlayLogThreshold.quarter,
            duration: duration,
            songId: songId,
          ),
          isNull,
        );
      }

      // Now play 25 real seconds from 30..55.
      for (var sec = 31; sec <= 54; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            threshold: PlayLogThreshold.quarter,
            duration: duration,
            songId: songId,
          ),
          isNull,
        );
      }
      expect(
        tracker.onPosition(
          const Duration(seconds: 55),
          isPlaying: true,
          threshold: PlayLogThreshold.quarter,
          duration: duration,
          songId: songId,
        ),
        songId,
      );

      // Completed resets state so looping under RepeatMode.one counts again.
      expect(tracker.onCompleted(songId: songId), isNull);
      for (var sec = 0; sec <= 24; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            threshold: PlayLogThreshold.quarter,
            duration: duration,
            songId: songId,
          ),
          isNull,
        );
      }
      expect(
        tracker.onPosition(
          const Duration(seconds: 25),
          isPlaying: true,
          threshold: PlayLogThreshold.quarter,
          duration: duration,
          songId: songId,
        ),
        songId,
      );
    });
  });
}

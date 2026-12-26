import 'package:flutter_test/flutter_test.dart';

import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:nexo/presentation/providers/play_log_tracker.dart';

void main() {
  group('PlayLogTracker', () {
    late PlayLogTracker tracker;

    setUp(() {
      tracker = PlayLogTracker();
    });

    test('25% default logs at 25% and does not double-log on complete', () {
      const songId = SongId(1);
      const duration = Duration(seconds: 200); // 25% = 50s

      for (var sec = 0; sec <= 49; sec++) {
        final logged = tracker.onPosition(
          Duration(seconds: sec),
          isPlaying: true,
          thresholdPercent: 25,
          maxCapSeconds: 60,
          duration: duration,
          songId: songId,
        );
        expect(logged, isNull);
      }

      final atThreshold = tracker.onPosition(
        const Duration(seconds: 50),
        isPlaying: true,
        thresholdPercent: 25,
        maxCapSeconds: 60,
        duration: duration,
        songId: songId,
      );
      expect(atThreshold, songId);

      expect(
        tracker.onPosition(
          const Duration(seconds: 120),
          isPlaying: true,
          thresholdPercent: 25,
          maxCapSeconds: 60,
          duration: duration,
          songId: songId,
        ),
        isNull,
      );
      expect(tracker.onCompleted(songId: songId), isNull);
    });

    test('1% threshold logs early without double-logging on completion', () {
      const songId = SongId(2);
      const duration = Duration(seconds: 200); // 1% = 2s

      for (var sec = 0; sec <= 1; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            thresholdPercent: 1,
            maxCapSeconds: 60,
            duration: duration,
            songId: songId,
          ),
          isNull,
        );
      }

      expect(
        tracker.onPosition(
          const Duration(seconds: 2),
          isPlaying: true,
          thresholdPercent: 1,
          maxCapSeconds: 60,
          duration: duration,
          songId: songId,
        ),
        songId,
      );
      expect(tracker.onCompleted(songId: songId), isNull);
    });

    test(
        'long-track seconds cap enforces 60s default and 15s steps, while 0 '
        'disables the cap', () {
      const cappedSong = SongId(3);
      const longDuration = Duration(minutes: 10); // 25% = 150s, 50% = 300s

      for (var sec = 0; sec <= 59; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            thresholdPercent: 25,
            maxCapSeconds: 60,
            duration: longDuration,
            songId: cappedSong,
          ),
          isNull,
        );
      }
      expect(
        tracker.onPosition(
          const Duration(seconds: 60),
          isPlaying: true,
          thresholdPercent: 25,
          maxCapSeconds: 60,
          duration: longDuration,
          songId: cappedSong,
        ),
        cappedSong,
      );

      tracker.reset();
      const steppedSong = SongId(4);
      for (var sec = 0; sec <= 74; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            thresholdPercent: 50,
            maxCapSeconds: 75,
            duration: longDuration,
            songId: steppedSong,
          ),
          isNull,
        );
      }
      expect(
        tracker.onPosition(
          const Duration(seconds: 75),
          isPlaying: true,
          thresholdPercent: 50,
          maxCapSeconds: 75,
          duration: longDuration,
          songId: steppedSong,
        ),
        steppedSong,
      );

      tracker.reset();
      const uncappedSong = SongId(9);
      for (var sec = 0; sec <= 299; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            thresholdPercent: 50,
            maxCapSeconds: 0,
            duration: longDuration,
            songId: uncappedSong,
          ),
          isNull,
        );
      }
      expect(
        tracker.onPosition(
          const Duration(seconds: 300),
          isPlaying: true,
          thresholdPercent: 50,
          maxCapSeconds: 0,
          duration: longDuration,
          songId: uncappedSong,
        ),
        uncappedSong,
      );
    });

    test('100% logs only when track finishes', () {
      const songId = SongId(5);
      const duration = Duration(seconds: 180);

      for (var sec = 0; sec <= 179; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            thresholdPercent: 100,
            maxCapSeconds: 60,
            duration: duration,
            songId: songId,
          ),
          isNull,
        );
      }

      expect(tracker.onCompleted(songId: songId), songId);
    });

    test('tracks under 30 seconds only log on natural completion', () {
      const songId = SongId(6);
      const duration = Duration(seconds: 20);

      for (var sec = 0; sec <= 19; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            thresholdPercent: 25,
            maxCapSeconds: 60,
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
      const songId = SongId(7);
      const duration = Duration(seconds: 200);

      for (var sec = 0; sec <= 5; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            thresholdPercent: 25,
            maxCapSeconds: 60,
            duration: duration,
            songId: songId,
          ),
          isNull,
        );
      }

      expect(
        tracker.onPosition(
          const Duration(seconds: 190),
          isPlaying: true,
          thresholdPercent: 25,
          maxCapSeconds: 60,
          duration: duration,
          songId: songId,
        ),
        isNull,
      );
    });

    test('paused ticks do not accumulate and replays/loops count again', () {
      const songId = SongId(8);
      const duration = Duration(seconds: 100); // 25% = 25s

      expect(
        tracker.onPosition(
          Duration.zero,
          isPlaying: true,
          thresholdPercent: 25,
          maxCapSeconds: 60,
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
            thresholdPercent: 25,
            maxCapSeconds: 60,
            duration: duration,
            songId: songId,
          ),
          isNull,
        );
      }

      for (var sec = 31; sec <= 54; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            thresholdPercent: 25,
            maxCapSeconds: 60,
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
          thresholdPercent: 25,
          maxCapSeconds: 60,
          duration: duration,
          songId: songId,
        ),
        songId,
      );

      expect(tracker.onCompleted(songId: songId), isNull);
      for (var sec = 0; sec <= 24; sec++) {
        expect(
          tracker.onPosition(
            Duration(seconds: sec),
            isPlaying: true,
            thresholdPercent: 25,
            maxCapSeconds: 60,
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
          thresholdPercent: 25,
          maxCapSeconds: 60,
          duration: duration,
          songId: songId,
        ),
        songId,
      );
    });
  });
}

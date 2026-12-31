import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/domain/entities/replay_gain_config.dart';

void main() {
  group('ReplayGainConfig.computeGainFactor', () {
    test('mode off always returns 1.0 regardless of tags or pre-amp', () {
      const config = ReplayGainConfig(
        mode: ReplayGainMode.off,
        preAmpDb: -6.0,
        preventClipping: false,
      );

      expect(
        config.computeGainFactor(trackGainDb: -18.0, albumGainDb: -20.0),
        1.0,
      );
    });

    test('track mode prefers trackGainDb and album mode prefers albumGainDb',
        () {
      const trackConfig = ReplayGainConfig(mode: ReplayGainMode.track);
      const albumConfig = ReplayGainConfig(mode: ReplayGainMode.album);

      // targetDb = -14.0 -> -20.0 gives -6 dB (~0.501), -17.0 gives -3 dB (~0.708).
      final trackGain = trackConfig.computeGainFactor(
        trackGainDb: -20.0,
        albumGainDb: -17.0,
      );
      final albumGain = albumConfig.computeGainFactor(
        trackGainDb: -20.0,
        albumGainDb: -17.0,
      );

      expect(trackGain, closeTo(0.501, 0.01));
      expect(albumGain, closeTo(0.708, 0.01));
    });

    test('album mode falls back to trackGainDb when albumGainDb is null', () {
      const config = ReplayGainConfig(mode: ReplayGainMode.album);
      expect(
        config.computeGainFactor(trackGainDb: -20.0, albumGainDb: null),
        closeTo(0.501, 0.01),
      );
    });

    test('pre-amp boosts quiet output and preventClipping clamps to 1.0', () {
      const clipped = ReplayGainConfig(
        mode: ReplayGainMode.track,
        preAmpDb: 6.0,
        preventClipping: true,
      );
      const boosted = ReplayGainConfig(
        mode: ReplayGainMode.track,
        preAmpDb: 6.0,
        preventClipping: false,
      );

      expect(
        clipped.computeGainFactor(trackGainDb: null, albumGainDb: null),
        1.0,
      );
      expect(
        boosted.computeGainFactor(trackGainDb: null, albumGainDb: null),
        ReplayGainConfig.maxBoostedLinearGain,
      );
      expect(
        boosted.computeGainFactor(
          trackGainDb: null,
          albumGainDb: null,
          maxLinearGain: 1.0,
        ),
        1.0,
      );
    });
  });
}

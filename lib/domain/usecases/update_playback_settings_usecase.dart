import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/playback_settings.dart';
import '../repositories/audio_player_repository.dart';
import '../repositories/playback_repository.dart';
import 'use_case.dart';

/// Persists new engine-wide [PlaybackSettings] AND applies them to the
/// live engine immediately as one business operation.
final class UpdatePlaybackSettingsUseCase
    implements UseCase<void, PlaybackSettings> {
  UpdatePlaybackSettingsUseCase(
    this._playbackRepository,
    this._audioPlayerRepository,
  );

  final PlaybackRepository _playbackRepository;
  final AudioPlayerRepository _audioPlayerRepository;

  @override
  Future<Result<void, Failure>> call(PlaybackSettings params) async {
    final saveResult = await _playbackRepository.savePlaybackSettings(params);
    return saveResult.asyncAndThen((_) async {
      final speedResult = await _audioPlayerRepository.setSpeed(params.speed);
      return speedResult.asyncAndThen((_) async {
        final crossfadeResult =
            await _audioPlayerRepository.setCrossfade(params.crossfade);
        return crossfadeResult.asyncAndThen((_) async {
          final replayGainResult =
              await _audioPlayerRepository.setReplayGain(params.replayGain);
          return replayGainResult.asyncAndThen(
            (_) => _audioPlayerRepository.setVolume(params.volume),
          );
        });
      });
    });
  }
}

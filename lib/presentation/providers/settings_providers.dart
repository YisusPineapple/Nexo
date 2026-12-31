import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/crossfade_config.dart';
import '../../domain/entities/playback_settings.dart';
import '../../domain/entities/playback_speed.dart';
import '../../domain/entities/replay_gain_config.dart';
import '../../domain/usecases/clear_cover_art_cache_usecase.dart';
import '../../domain/usecases/update_playback_settings_usecase.dart';
import '../../domain/usecases/use_case.dart';
import 'for_you_provider.dart';
import 'library_providers.dart';
import 'repository_providers.dart';

final playbackSettingsProvider = FutureProvider<PlaybackSettings>((ref) async {
  final repo = ref.watch(playbackRepositoryProvider);
  final result = await repo.getPlaybackSettings();
  return result.when(ok: (settings) => settings, err: (e) => throw e);
});

final settingsControllerProvider = Provider<SettingsController>((ref) {
  return SettingsController(ref);
});

class SettingsController {
  SettingsController(this._ref);
  final Ref _ref;

  static const _channel =
      MethodChannel('io.github.yisus.nexo/notification_diagnostics');

  Future<String?> updateCrossfade(
    CrossfadeMode mode,
    Duration duration, {
    required bool isAutoDuration,
  }) async {
    final current = _ref.read(playbackSettingsProvider).valueOrNull;
    if (current == null) {
      return null;
    }

    final newCrossfadeResult = CrossfadeConfig.create(
      mode: mode,
      duration: duration,
      isAutoDuration: isAutoDuration,
    );

    if (newCrossfadeResult.isOk) {
      final newSettings =
          current.copyWith(crossfade: newCrossfadeResult.valueOrNull);
      return _applyAndSave(newSettings);
    }

    final errorMsg = newCrossfadeResult.when(
      ok: (_) => null,
      err: (e) => e.message,
    );
    debugPrint('Error updating crossfade: $errorMsg');
    return errorMsg;
  }

  Future<String?> updateSpeed(double multiplier, bool pitchCorrection) async {
    final current = _ref.read(playbackSettingsProvider).valueOrNull;
    if (current == null) {
      return null;
    }

    final newSpeedResult = PlaybackSpeed.create(
      multiplier: multiplier,
      pitchCorrectionEnabled: pitchCorrection,
    );

    if (newSpeedResult.isOk) {
      final newSettings = current.copyWith(speed: newSpeedResult.valueOrNull);
      return _applyAndSave(newSettings);
    }

    final errorMsg = newSpeedResult.when(
      ok: (_) => null,
      err: (e) => e.message,
    );
    debugPrint('Error updating speed: $errorMsg');
    return errorMsg;
  }

  Future<String?> updateReplayGain({
    ReplayGainMode? mode,
    double? preAmpDb,
    bool? preventClipping,
  }) async {
    final current = _ref.read(playbackSettingsProvider).valueOrNull ??
        PlaybackSettings.defaults;
    final updated = current.copyWith(
      replayGain: current.replayGain.copyWith(
        mode: mode,
        preAmpDb: preAmpDb,
        preventClipping: preventClipping,
      ),
    );
    return _applyAndSave(updated);
  }

  Future<String?> updateVolume(double volume) async {
    final current = _ref.read(playbackSettingsProvider).valueOrNull ??
        PlaybackSettings.defaults;
    final updated = current.copyWith(
      volume: volume.clamp(
        PlaybackSettings.minVolume,
        PlaybackSettings.maxVolume,
      ),
    );
    return _applyAndSave(updated);
  }

  Future<String?> toggleFineVolumeControl(bool enabled) async {
    final current = _ref.read(playbackSettingsProvider).valueOrNull ??
        PlaybackSettings.defaults;
    return _applyAndSave(current.copyWith(fineVolumeControl: enabled));
  }

  Future<String?> updateLoudVolumeWarningPercent(int percent) async {
    final current = _ref.read(playbackSettingsProvider).valueOrNull ??
        PlaybackSettings.defaults;
    return _applyAndSave(current.copyWith(loudVolumeWarningPercent: percent));
  }

  Future<String?> _applyAndSave(PlaybackSettings settings) async {
    final useCase = UpdatePlaybackSettingsUseCase(
      _ref.read(playbackRepositoryProvider),
      _ref.read(audioPlayerRepositoryProvider),
    );
    final result = await useCase.call(settings);
    if (result.isOk) {
      _ref.invalidate(playbackSettingsProvider);
      return null;
    }

    final errorMsg = result.when(
      ok: (_) => null,
      err: (e) => e.message,
    );
    debugPrint('Error applying and saving settings: $errorMsg');
    return errorMsg;
  }

  Future<String?> forceLibraryRefresh({bool forceFullRescan = false}) async {
    final notifier = _ref.read(indexDirectoriesControllerProvider.notifier);
    if (notifier.isRunning) {
      return 'A scan is already in progress. Please wait.';
    }

    await notifier.refreshLibrary(forceFullRescan: forceFullRescan);
    final state = _ref.read(indexDirectoriesControllerProvider);
    if (state is AsyncError<IndexingProgress?>) {
      final error = state.error;
      return error is Failure ? error.message : error.toString();
    }
    return null;
  }

  Future<String?> clearCoverArtCache() async {
    final useCase =
        ClearCoverArtCacheUseCase(_ref.read(songRepositoryProvider));
    final result = await useCase.call(const NoParams());
    if (result.isOk) {
      _ref.invalidate(sortedSongsProvider);
      _ref.invalidate(forYouControllerProvider);
      try {
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();
      } catch (_) {
        // Binding may not be initialized in headless unit tests.
      }
    }
    return result.when(
      ok: (_) => null,
      err: (failure) => failure.message,
    );
  }

  Future<bool> requestBatteryOptimizationExemption() async {
    final status = await Permission.ignoreBatteryOptimizations.request();
    return status.isGranted;
  }

  Future<bool> openAutostartSettings() async {
    try {
      final result = await _channel.invokeMethod<bool>('openAutostartSettings');
      return result ?? false;
    } catch (e) {
      debugPrint('Failed to open autostart settings: $e');
      return false;
    }
  }
}

// --- Equalizer State (UI Only for now) ---
final equalizerBandsProvider = StateProvider<List<double>>((ref) {
  return List.filled(10, 0.0);
});
final equalizerEnabledProvider = StateProvider<bool>((ref) => false);
final equalizerPresetProvider = StateProvider<String>((ref) => 'Custom');

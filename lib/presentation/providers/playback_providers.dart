import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/failures.dart';
import '../../core/utils/crash_logger.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/crossfade_config.dart';
import '../../domain/entities/item_interaction.dart';
import '../../domain/entities/playback_queue.dart';
import '../../domain/entities/playback_settings.dart';
import '../../domain/entities/playback_transition.dart';
import '../../domain/entities/queue_source.dart';
import '../../domain/entities/repeat_mode.dart';
import '../../domain/entities/song.dart';
import '../../domain/usecases/handle_playback_error_usecase.dart';
import '../../domain/usecases/listening_stats_usecases.dart';
import '../../domain/usecases/multi_queue_usecases.dart';
import '../../domain/usecases/play_queue_usecase.dart';
import '../../domain/usecases/reorder_queue_usecase.dart';
import '../../domain/usecases/restore_session_usecase.dart';
import '../../domain/usecases/shuffle_queue_usecase.dart';
import '../../domain/usecases/use_case.dart';
import '../../domain/usecases/user_metrics_usecases.dart';
import '../../domain/value_objects/queue_id.dart';
import '../../domain/value_objects/song_id.dart';
import 'app_preferences_provider.dart';
import 'for_you_provider.dart';
import 'play_log_tracker.dart';
import 'playback_queue_callbacks.dart';
import 'queue_manager_provider.dart';
import 'repository_providers.dart';
import 'serialized_task_queue.dart';
import 'settings_providers.dart';
import 'user_metrics_providers.dart';

final positionStreamProvider = StreamProvider<Duration>((ref) {
  return ref.watch(audioPlayerRepositoryProvider).positionStream;
});

final durationStreamProvider = StreamProvider<Duration?>((ref) {
  return ref.watch(audioPlayerRepositoryProvider).durationStream;
});

final playingStreamProvider = StreamProvider<bool>((ref) {
  return ref.watch(audioPlayerRepositoryProvider).playingStream;
});

final sleepTimerProvider = StreamProvider<Duration?>((ref) {
  return ref.watch(audioPlayerRepositoryProvider).sleepTimerStream;
});

final transitionStateProvider = StreamProvider<PlaybackTransitionState>((ref) {
  return ref.watch(audioPlayerRepositoryProvider).transitionStream;
});

/// Reactive like/dislike interaction for the currently active track, watched
/// by [NexoApp] to keep Android notification buttons in sync with the UI.
final currentSongInteractionProvider = Provider<InteractionType?>((ref) {
  final songId = ref.watch(
    playbackControllerProvider.select((q) => q.valueOrNull?.currentSong?.id),
  );
  if (songId == null) {
    return null;
  }
  return ref
      .watch(
        itemInteractionProvider(
          (id: songId.value.toString(), type: ItemType.song),
        ),
      )
      .valueOrNull;
});

/// Surfaces terminal/unrecoverable [PlaybackFailure]s (engine errors,
/// RepeatMode.one decode errors, or tripped consecutive-decode circuit
/// breakers) to Presentation. Cleared when healthy playback resumes or a new
/// playback action starts.
final playbackErrorProvider = StateProvider<PlaybackFailure?>((ref) => null);

final playbackControllerProvider =
    AsyncNotifierProvider<PlaybackController, PlaybackQueue?>(
  PlaybackController.new,
);

class PlaybackController extends AsyncNotifier<PlaybackQueue?> {
  static const int maxConsecutiveDecodeErrors = 5;
  static const int _autoplayBatchSize = 8;

  // Serializes onQueueAdvanced, onQueueEnded, and ADR-002 error recovery
  // through one FIFO queue (ADR-001 §10.1, ADR-002 Decision 5).
  final _advanceQueue = SerializedTaskQueue();
  final _interactionQueue = SerializedTaskQueue();
  final _playLogTracker = PlayLogTracker();
  final Set<int> _autoplayExcludedSongIds = <int>{};
  int _consecutiveDecodeErrors = 0;

  @override
  Future<PlaybackQueue?> build() async {
    _playLogTracker.reset();

    final restoreUseCase = RestoreSessionUseCase(
      ref.watch(playbackRepositoryProvider),
      ref.watch(audioPlayerRepositoryProvider),
    );
    final result = await restoreUseCase.call(const NoParams());
    final queue = result.valueOrNull;

    final handler = ref.read(audioHandlerProvider);
    final queueCallbacks = PlaybackQueueCallbacks(
      readQueue: () => state.valueOrNull,
      writeQueue: (newQueue) {
        state = AsyncData(newQueue);
      },
      saveQueue: (newQueue) =>
          ref.read(playbackRepositoryProvider).saveQueue(newQueue),
      stopEngine: () => ref.read(audioPlayerRepositoryProvider).stop(),
      loadAutoplaySongs: _loadAutoplaySongsForQueue,
      resumeAutoplayQueue: (nextQueue) async {
        final audioRepo = ref.read(audioPlayerRepositoryProvider);
        handler.setShuffleEnabled(nextQueue.shuffleEnabled);
        final syncRes = await audioRepo.updateQueue(
          nextQueue.songs,
          currentIndex: nextQueue.currentIndex,
          repeatMode: nextQueue.repeatMode,
        );
        if (syncRes.isErr) {
          return syncRes;
        }
        return audioRepo.resume();
      },
      serializer: _advanceQueue,
    );
    handler.onQueueAdvanced = queueCallbacks.onAdvanced;
    handler.onQueueEnded = queueCallbacks.onEnded;

    Future<void> syncInteractionForSong(Song? song) async {
      if (song == null) {
        handler.setCurrentSongInteraction(null);
        return;
      }
      final GetInteractionUseCase getInteraction;
      try {
        getInteraction = GetInteractionUseCase(
          ref.read(userMetricsRepositoryProvider),
        );
      } on UnimplementedError {
        // Unit-test ProviderContainers for PlaybackController do not always
        // override appDatabaseProvider / userMetricsRepositoryProvider.
        return;
      }
      final fresh = await getInteraction.call(
        (itemId: song.id.value.toString(), itemType: ItemType.song),
      );
      if (fresh.isOk && state.valueOrNull?.currentSong?.id == song.id) {
        handler.setCurrentSongInteraction(fresh.valueOrNull);
      }
    }

    Future<void> toggleCurrentSongInteraction(InteractionType type) {
      return _interactionQueue.enqueue(() async {
        final song = state.valueOrNull?.currentSong;
        if (song == null) {
          return;
        }
        final songIdStr = song.id.value.toString();
        final error = await ref
            .read(userMetricsControllerProvider)
            .toggleInteraction(songIdStr, ItemType.song, type);
        if (error != null) {
          return;
        }
        await syncInteractionForSong(song);
      });
    }

    handler.onToggleLike = () {
      unawaited(toggleCurrentSongInteraction(InteractionType.like));
    };
    handler.onToggleDislike = () {
      unawaited(toggleCurrentSongInteraction(InteractionType.dislike));
    };
    handler.onToggleShuffle = () {
      unawaited(toggleShuffle());
    };
    handler.onCycleRepeat = () {
      unawaited(toggleRepeatMode());
    };
    handler.onSetRepeatMode = (mode) {
      unawaited(setRepeatMode(mode));
    };
    handler.onCloseRequested = () {
      unawaited(stop());
    };
    ref.onDispose(() {
      handler.onToggleLike = null;
      handler.onToggleDislike = null;
      handler.onToggleShuffle = null;
      handler.onCycleRepeat = null;
      handler.onSetRepeatMode = null;
      handler.onCloseRequested = null;
    });

    final audioRepo = ref.read(audioPlayerRepositoryProvider);

    final errorSub = audioRepo.errorStream.listen((failure) {
      unawaited(_handleEngineError(failure));
    });
    ref.onDispose(() => unawaited(errorSub.cancel()));

    final playingSub = audioRepo.playingStream.listen((isPlaying) {
      if (isPlaying) {
        _consecutiveDecodeErrors = 0;
        ref.read(playbackErrorProvider.notifier).state = null;
      }
    });
    ref.onDispose(() => unawaited(playingSub.cancel()));

    final positionLogSub = audioRepo.positionStream.listen((position) {
      final currentSong = state.valueOrNull?.currentSong;
      final isPlaying = ref.read(playingStreamProvider).valueOrNull ?? false;
      final duration =
          ref.read(durationStreamProvider).valueOrNull ?? currentSong?.duration;
      final prefs = ref.read(appPreferencesProvider);
      final loggedId = _playLogTracker.onPosition(
        position,
        isPlaying: isPlaying,
        thresholdPercent: prefs.playLogThresholdPercent,
        maxCapSeconds: prefs.playLogMaxCapSeconds,
        duration: duration,
        songId: currentSong?.id,
      );
      if (loggedId != null) {
        _recordSongPlay(loggedId);
      }
    });
    ref.onDispose(() => unawaited(positionLogSub.cancel()));

    final completedSub = audioRepo.completedStream.listen((_) {
      final currentSong = state.valueOrNull?.currentSong;
      final loggedId = _playLogTracker.onCompleted(songId: currentSong?.id);
      if (loggedId != null) {
        _recordSongPlay(loggedId);
      }
    });
    ref.onDispose(() => unawaited(completedSub.cancel()));

    ref.listen(
      appPreferencesProvider.select((prefs) => prefs.performanceProfile),
      (prev, next) {
        unawaited(
          ref.read(audioPlayerRepositoryProvider).setPerformanceProfile(next),
        );
      },
      fireImmediately: true,
    );

    ref.listen(
      appPreferencesProvider,
      (prev, next) {
        handler.setNotificationPreferences(next);
      },
      fireImmediately: true,
    );

    ref.listen<AsyncValue<PlaybackSettings>>(
      playbackSettingsProvider,
      (prev, next) {
        next.whenData((settings) {
          unawaited(audioRepo.setSpeed(settings.speed));
          unawaited(
            audioRepo.setCrossfade(
              _effectiveCrossfadeForQueue(state.valueOrNull, settings),
            ),
          );
          unawaited(audioRepo.setReplayGain(settings.replayGain));
          unawaited(audioRepo.setVolume(settings.volume));
        });
      },
      fireImmediately: true,
    );

    listenSelf((prev, next) {
      final prevQueue = prev?.valueOrNull;
      final prevSong = prevQueue?.currentSong;
      final nextQueue = next.valueOrNull;
      final nextSong = nextQueue?.currentSong;
      handler.setShuffleEnabled(nextQueue?.shuffleEnabled ?? false);
      if (prevQueue?.transitionRule != nextQueue?.transitionRule) {
        _applyEffectiveCrossfade(nextQueue);
      }
      if (prevSong?.id != nextSong?.id) {
        handler.setCurrentSongInteraction(null);
        if (nextSong != null) {
          unawaited(syncInteractionForSong(nextSong));
        }
      }
    });

    if (queue != null) {
      handler.setShuffleEnabled(queue.shuffleEnabled);
      _applyEffectiveCrossfade(queue);
      unawaited(syncInteractionForSong(queue.currentSong));
      await audioRepo.updateQueue(
        queue.songs,
        currentIndex: queue.currentIndex,
        repeatMode: queue.repeatMode,
      );
    }

    final timer = Timer.periodic(const Duration(seconds: 15), (_) async {
      final isPlaying = ref.read(playingStreamProvider).valueOrNull ?? false;
      final currentQueue = state.valueOrNull;
      if (isPlaying && currentQueue != null) {
        await _persistCurrentPosition(currentQueue);
      }
    });
    ref.onDispose(() {
      timer.cancel();
    });

    return queue;
  }

  CrossfadeConfig _effectiveCrossfadeForQueue(
    PlaybackQueue? queue,
    PlaybackSettings settings,
  ) {
    final rule = queue?.transitionRule ?? QueueTransitionRule.inheritGlobal;
    switch (rule) {
      case QueueTransitionRule.inheritGlobal:
        return settings.crossfade;
      case QueueTransitionRule.gapless:
        return CrossfadeConfig.disabled;
      case QueueTransitionRule.crossfade:
        if (settings.crossfade.mode != CrossfadeMode.disabled) {
          return settings.crossfade;
        }
        return CrossfadeConfig.create(
              mode: CrossfadeMode.fixed,
              duration: const Duration(seconds: 4),
            ).valueOrNull ??
            CrossfadeConfig.disabled;
    }
  }

  void _applyEffectiveCrossfade(PlaybackQueue? queue) {
    final settings = ref.read(playbackSettingsProvider).valueOrNull ??
        PlaybackSettings.defaults;
    unawaited(
      ref.read(audioPlayerRepositoryProvider).setCrossfade(
            _effectiveCrossfadeForQueue(queue, settings),
          ),
    );
  }

  Future<List<Song>> _loadAutoplaySongsForQueue(
    PlaybackQueue finishedQueue,
  ) async {
    try {
      final feedUseCase = GetForYouFeedUseCase(
        ref.read(userMetricsRepositoryProvider),
      );
      final feedResult = await feedUseCase.call(null);
      if (feedResult.isErr) {
        return const [];
      }
      final feed = feedResult.valueOrNull!;
      final existingIds = finishedQueue.songs.map((s) => s.id.value).toSet();
      final seen = <int>{...existingIds, ..._autoplayExcludedSongIds};
      final picks = <Song>[];

      for (final candidate in [
        ...feed.dailyMix,
        ...feed.recentlyPlayed,
        ...feed.topTracks,
      ]) {
        if (seen.add(candidate.id.value)) {
          picks.add(candidate);
          _autoplayExcludedSongIds.add(candidate.id.value);
          if (picks.length >= _autoplayBatchSize) {
            break;
          }
        }
      }
      return picks;
    } on UnimplementedError {
      return const [];
    } catch (_) {
      return const [];
    }
  }

  void resetAutoplayRecommendations() {
    _autoplayExcludedSongIds.clear();
  }

  void _recordSongPlay(SongId songId) {
    final logUseCase =
        LogSongPlayUseCase(ref.read(userMetricsRepositoryProvider));
    unawaited(logUseCase.call(songId));
    ref.invalidate(forYouControllerProvider);
  }

  void updateSongLyricOffset(SongId songId, int lyricOffsetMs) {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return;
    }
    final updated = currentQueue.withSongLyricOffset(songId, lyricOffsetMs);
    if (!identical(updated, currentQueue)) {
      state = AsyncData(updated);
    }
  }

  Future<void> _persistCurrentPosition(PlaybackQueue currentQueue) async {
    final pos = ref.read(positionStreamProvider).valueOrNull ?? Duration.zero;
    final repo = ref.read(playbackRepositoryProvider);
    await repo.updateQueuePosition(currentQueue.id, pos);
    await repo.saveActiveSession((
      activeQueueId: currentQueue.id,
      position: pos,
    ));
  }

  Future<void> _handleEngineError(PlaybackFailure failure) {
    return _advanceQueue.enqueue(() async {
      final currentQueue = state.valueOrNull;
      if (currentQueue == null || currentQueue.currentIndex < 0) {
        return;
      }

      if (failure.reason != PlaybackFailureReason.decodeError) {
        _consecutiveDecodeErrors = 0;
        await ref.read(audioPlayerRepositoryProvider).stop();
        ref.read(playbackErrorProvider.notifier).state = failure;
        CrashLogger.logEvent(
          'playback.error',
          'Terminal engineError; stopped playback',
        );
        return;
      }

      if (currentQueue.repeatMode == RepeatMode.one) {
        _consecutiveDecodeErrors = 0;
        await ref.read(audioPlayerRepositoryProvider).stop();
        ref.read(playbackErrorProvider.notifier).state = failure;
        CrashLogger.logEvent(
          'playback.error',
          'DecodeError under RepeatMode.one; stopped without looping',
        );
        return;
      }

      final budget = math.min(
        maxConsecutiveDecodeErrors,
        currentQueue.songs.length,
      );
      _consecutiveDecodeErrors++;
      if (_consecutiveDecodeErrors > budget) {
        _consecutiveDecodeErrors = 0;
        await ref.read(audioPlayerRepositoryProvider).stop();
        ref.read(playbackErrorProvider.notifier).state = failure;
        CrashLogger.logEvent(
          'playback.error',
          'DecodeError circuit breaker tripped after $budget failures',
        );
        return;
      }

      final useCase = HandlePlaybackErrorUseCase(
        ref.read(playbackRepositoryProvider),
        ref.read(audioPlayerRepositoryProvider),
      );

      var activeQueue = currentQueue;
      while (true) {
        final result = await useCase.call((
          queueId: activeQueue.id,
          error: failure,
        ));

        final shouldStop = await result.when(
          ok: (newQueue) async {
            if (newQueue != null) {
              state = AsyncData(newQueue);
              if (newQueue.currentSong == null) {
                _consecutiveDecodeErrors = 0;
                ref.read(playbackErrorProvider.notifier).state = failure;
              }
            }
            return true;
          },
          err: (err) async {
            if (err is PlaybackFailure &&
                err.reason == PlaybackFailureReason.decodeError) {
              final persisted = await ref
                  .read(playbackRepositoryProvider)
                  .getQueue(activeQueue.id);
              if (persisted.isOk && persisted.valueOrNull != null) {
                activeQueue = persisted.valueOrNull!;
                state = AsyncData(activeQueue);
              }
              _consecutiveDecodeErrors++;
              if (_consecutiveDecodeErrors <= budget &&
                  activeQueue.currentIndex >= 0 &&
                  activeQueue.repeatMode != RepeatMode.one) {
                return false;
              }
              _consecutiveDecodeErrors = 0;
              await ref.read(audioPlayerRepositoryProvider).stop();
              ref.read(playbackErrorProvider.notifier).state = err;
              CrashLogger.logEvent(
                'playback.error',
                'DecodeError circuit breaker tripped during recovery '
                    '(budget=$budget)',
              );
              return true;
            }

            _consecutiveDecodeErrors = 0;
            await ref.read(audioPlayerRepositoryProvider).stop();
            if (err is PlaybackFailure) {
              ref.read(playbackErrorProvider.notifier).state = err;
            }
            CrashLogger.logEvent(
              'playback.error',
              'Playback error recovery failed (${err.runtimeType})',
            );
            return true;
          },
        );

        if (shouldStop) {
          break;
        }
      }
    });
  }

  void _resetErrorTracking() {
    _consecutiveDecodeErrors = 0;
    ref.read(playbackErrorProvider.notifier).state = null;
  }

  Future<void> _setQueueState(PlaybackQueue queue) async {
    state = AsyncData(queue);
    ref.read(audioHandlerProvider).setShuffleEnabled(queue.shuffleEnabled);
    _applyEffectiveCrossfade(queue);
    await ref.read(audioPlayerRepositoryProvider).updateQueue(
          queue.songs,
          currentIndex: queue.currentIndex,
          repeatMode: queue.repeatMode,
        );
  }

  Future<String?> _mutateQueue(
    QueueId targetId,
    Result<PlaybackQueue, Failure> Function(PlaybackQueue queue) transform, {
    bool syncAudio = false,
  }) async {
    final active = state.valueOrNull;
    PlaybackQueue? targetQueue = active?.id == targetId ? active : null;
    if (targetQueue == null) {
      final fetched =
          await ref.read(playbackRepositoryProvider).getQueue(targetId);
      if (fetched.isErr) {
        return fetched.when(ok: (_) => null, err: (e) => e.message);
      }
      targetQueue = fetched.valueOrNull;
    }
    if (targetQueue == null) {
      return 'Queue not found.';
    }

    final mutated = transform(targetQueue);
    if (mutated.isErr) {
      return mutated.when(ok: (_) => null, err: (e) => e.message);
    }

    final updated = mutated.valueOrNull!;
    final saveResult =
        await ref.read(playbackRepositoryProvider).saveQueue(updated);
    if (saveResult.isErr) {
      return saveResult.when(ok: (_) => null, err: (e) => e.message);
    }

    if (active?.id == targetId) {
      if (syncAudio) {
        await _setQueueState(updated);
      } else {
        state = AsyncData(updated);
        ref
            .read(audioHandlerProvider)
            .setShuffleEnabled(updated.shuffleEnabled);
        _applyEffectiveCrossfade(updated);
      }
    }
    ref.invalidate(queueManagerControllerProvider);
    return null;
  }

  Future<void> playQueue(QueueId queueId) async {
    final useCase = PlayQueueUseCase(
      ref.read(playbackRepositoryProvider),
      ref.read(audioPlayerRepositoryProvider),
    );
    final result = await useCase.play(queueId);
    if (result.isOk) {
      _resetErrorTracking();
      final queueResult =
          await ref.read(playbackRepositoryProvider).getQueue(queueId);
      if (queueResult.isOk) {
        await _setQueueState(queueResult.valueOrNull!);
      }
    } else {
      final err = result.when(ok: (_) => null, err: (e) => e);
      if (err is PlaybackFailure) {
        ref.read(playbackErrorProvider.notifier).state = err;
      }
    }
  }

  Future<String?> playSongs({
    required String queueIdStr,
    required List<Song> songs,
    required int startIndex,
    required QueueSource source,
    bool openAsNewTab = false,
  }) async {
    final totalWatch = Stopwatch()..start();
    _resetErrorTracking();
    final previousSongId = state.valueOrNull?.currentSong?.id;
    final queueId = QueueId(queueIdStr);
    final queueResult = PlaybackQueue.create(
      id: queueId,
      songs: songs,
      currentIndex: startIndex,
      source: source,
    );
    if (queueResult.isErr) {
      return queueResult.when(ok: (_) => null, err: (e) => e.message);
    }

    final initialQueue = queueResult.valueOrNull!;
    final useCase = OpenQueueUseCase(
      ref.read(playbackRepositoryProvider),
      ref.read(audioPlayerRepositoryProvider),
    );
    final openWatch = Stopwatch()..start();
    final result = await useCase.call((
      queue: initialQueue,
      asNewTab: openAsNewTab,
    ));
    openWatch.stop();
    if (result.isErr) {
      return result.when(ok: (_) => null, err: (e) => e.message);
    }

    final persistedSessionId =
        (await ref.read(playbackRepositoryProvider).getLastSession())
            .valueOrNull
            ?.activeQueueId;
    final effectiveQueueId = persistedSessionId ??
        (openAsNewTab ? queueId : (state.valueOrNull?.id ?? queueId));

    final effectiveQueue = initialQueue.withId(effectiveQueueId);
    state = AsyncData(effectiveQueue);
    _applyEffectiveCrossfade(effectiveQueue);
    ref.invalidate(queueManagerControllerProvider);

    final audioRepo = ref.read(audioPlayerRepositoryProvider);
    if (previousSongId != null &&
        previousSongId == effectiveQueue.currentSong?.id) {
      _playLogTracker.reset();
      await audioRepo.seekTo(Duration.zero);
    }

    final resumeWatch = Stopwatch()..start();
    final resumeResult = await audioRepo.resume();
    resumeWatch.stop();
    totalWatch.stop();
    CrashLogger.logEvent(
      'audio.latency',
      'phase=play_songs open_queue_ms=${openWatch.elapsedMilliseconds} '
          'resume_ms=${resumeWatch.elapsedMilliseconds} '
          'total_ms=${totalWatch.elapsedMilliseconds}',
    );
    if (resumeResult.isErr) {
      final err = resumeResult.when(ok: (_) => null, err: (e) => e);
      if (err is PlaybackFailure) {
        ref.read(playbackErrorProvider.notifier).state = err;
      }
      return err?.message;
    }

    return null;
  }

  Future<void> switchQueue(QueueId id) async {
    final watch = Stopwatch()..start();
    final currentQueue = state.valueOrNull;
    if (currentQueue != null) {
      unawaited(_persistCurrentPosition(currentQueue));
    }

    final useCase = SwitchQueueUseCase(
      ref.read(playbackRepositoryProvider),
      ref.read(audioPlayerRepositoryProvider),
    );
    final result = await useCase.call(id);
    watch.stop();
    CrashLogger.logEvent(
      'audio.latency',
      'phase=switch_queue ms=${watch.elapsedMilliseconds}',
    );
    if (result.isOk) {
      _resetErrorTracking();
      _playLogTracker.reset();
      final nextQueue = result.valueOrNull!;
      state = AsyncData(nextQueue);
      _applyEffectiveCrossfade(nextQueue);
      ref.invalidate(queueManagerControllerProvider);
    }
  }

  Future<String?> closeQueue(QueueId id) async {
    final currentQueue = state.valueOrNull;
    final useCase = CloseQueueUseCase(
      ref.read(playbackRepositoryProvider),
      ref.read(audioPlayerRepositoryProvider),
    );
    final result = await useCase.call((
      queueIdToClose: id,
      activeQueueId: currentQueue?.id,
    ));
    if (result.isOk) {
      final newActiveQueue = result.valueOrNull;
      if (currentQueue?.id == id) {
        _resetErrorTracking();
        _playLogTracker.reset();
        state = AsyncData(newActiveQueue);
        _applyEffectiveCrossfade(newActiveQueue);
      }
      ref.invalidate(queueManagerControllerProvider);
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  Future<String?> addSongNext(Song song) async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return 'No active queue.';
    }
    return _mutateQueue(
      currentQueue.id,
      (q) => q.withSongAddedNext(song),
      syncAudio: true,
    );
  }

  Future<String?> addSongLast(Song song) async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return 'No active queue.';
    }
    return _mutateQueue(
      currentQueue.id,
      (q) => q.withSongAddedLast(song),
      syncAudio: true,
    );
  }

  Future<({int added, int skipped, String? error})> addSongsNext(
    List<Song> songs,
  ) async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return (added: 0, skipped: 0, error: 'No active queue.');
    }
    if (songs.isEmpty) {
      return (added: 0, skipped: 0, error: null);
    }

    var added = 0;
    var skipped = 0;
    final err = await _mutateQueue(
      currentQueue.id,
      (q) {
        var working = q;
        added = 0;
        skipped = 0;
        for (final song in songs.reversed) {
          final res = working.withSongAddedNext(song);
          if (res.isOk) {
            working = res.valueOrNull!;
            added++;
          } else {
            skipped++;
          }
        }
        if (added == 0) {
          return const Err(
            ValidationFailure('All selected songs are already in this queue.'),
          );
        }
        return Ok(working);
      },
      syncAudio: true,
    );
    if (err != null) {
      return (added: 0, skipped: skipped, error: err);
    }
    return (added: added, skipped: skipped, error: null);
  }

  Future<({int added, int skipped, String? error})> addSongsLast(
    List<Song> songs,
  ) async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return (added: 0, skipped: 0, error: 'No active queue.');
    }
    if (songs.isEmpty) {
      return (added: 0, skipped: 0, error: null);
    }

    var added = 0;
    var skipped = 0;
    final err = await _mutateQueue(
      currentQueue.id,
      (q) {
        var working = q;
        added = 0;
        skipped = 0;
        for (final song in songs) {
          final res = working.withSongAddedLast(song);
          if (res.isOk) {
            working = res.valueOrNull!;
            added++;
          } else {
            skipped++;
          }
        }
        if (added == 0) {
          return const Err(
            ValidationFailure('All selected songs are already in this queue.'),
          );
        }
        return Ok(working);
      },
      syncAudio: true,
    );
    if (err != null) {
      return (added: 0, skipped: skipped, error: err);
    }
    return (added: added, skipped: skipped, error: null);
  }

  Future<String?> removeSongAt(int index) async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return null;
    }
    final wasPlaying = ref.read(playingStreamProvider).valueOrNull ?? false;
    final removingCurrent = index == currentQueue.currentIndex;

    final err = await _mutateQueue(
      currentQueue.id,
      (q) => q.withSongRemovedAt(index),
      syncAudio: true,
    );
    if (err != null) {
      return err;
    }

    final updated = state.valueOrNull;
    if (updated == null || updated.isEmpty) {
      await ref.read(audioPlayerRepositoryProvider).stop();
    } else if (removingCurrent && wasPlaying) {
      await ref.read(audioPlayerRepositoryProvider).resume();
    }
    return null;
  }

  Future<String?> restoreSongAt(int index, Song song) async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return null;
    }
    return _mutateQueue(
      currentQueue.id,
      (q) => q.withSongInsertedAt(index, song),
      syncAudio: true,
    );
  }

  Future<String?> removeDuplicates() async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return null;
    }
    return _mutateQueue(
      currentQueue.id,
      (q) => q.withDuplicatesRemoved(),
      syncAudio: true,
    );
  }

  Future<String?> clearQueue() async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return null;
    }
    final err = await _mutateQueue(
      currentQueue.id,
      (q) => q.withCleared(),
      syncAudio: false,
    );
    if (err != null) {
      return err;
    }
    await ref.read(audioPlayerRepositoryProvider).stop();
    return null;
  }

  Future<String?> renameQueue(QueueId id, String? newName) {
    return _mutateQueue(id, (q) => Ok(q.withName(newName)));
  }

  Future<String?> setQueueLocked(QueueId id, bool locked) {
    return _mutateQueue(id, (q) => Ok(q.withLocked(locked)));
  }

  Future<String?> setQueueAllowDuplicates(QueueId id, bool allow) {
    return _mutateQueue(id, (q) => Ok(q.withAllowDuplicates(allow)));
  }

  Future<String?> setQueueAlbumStraightThrough(
    QueueId id,
    bool straightThrough,
  ) {
    return _mutateQueue(
      id,
      (q) {
        var next = q.withAlbumStraightThrough(straightThrough);
        if (straightThrough && next.shuffleEnabled) {
          next = next.withShuffleDisabled();
        }
        return Ok(next);
      },
      syncAudio: true,
    );
  }

  Future<String?> setQueueAutoplayEnabled(QueueId id, bool enabled) {
    return _mutateQueue(id, (q) => Ok(q.withAutoplayEnabled(enabled)));
  }

  Future<String?> setQueueTransitionRule(
    QueueId id,
    QueueTransitionRule rule,
  ) {
    return _mutateQueue(id, (q) => Ok(q.withTransitionRule(rule)));
  }

  Future<String?> duplicateQueue(QueueId id) async {
    final useCase = DuplicateQueueUseCase(ref.read(playbackRepositoryProvider));
    final result = await useCase.call(id);
    if (result.isOk) {
      ref.invalidate(queueManagerControllerProvider);
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  Future<void> togglePlayPause() async {
    final isPlaying = ref.read(playingStreamProvider).valueOrNull ?? false;
    final repo = ref.read(audioPlayerRepositoryProvider);
    if (isPlaying) {
      await repo.pause();
      final currentQueue = state.valueOrNull;
      if (currentQueue != null) {
        unawaited(_persistCurrentPosition(currentQueue));
      }
    } else {
      await repo.resume();
    }
  }

  Future<void> skipNext() async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return;
    }
    await ref.read(audioPlayerRepositoryProvider).advanceToNext();
  }

  Future<void> skipPrevious() async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return;
    }
    await ref.read(audioPlayerRepositoryProvider).advanceToPrevious();
  }

  Future<void> skipToIndex(int index) async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return;
    }
    _resetErrorTracking();
    final wasSameSong = currentQueue.currentIndex == index;
    final updated = currentQueue.withCurrentIndex(index);
    if (updated.isOk) {
      final newQueue = updated.valueOrNull!;
      await ref.read(playbackRepositoryProvider).saveQueue(newQueue);
      await _setQueueState(newQueue);

      final audioRepo = ref.read(audioPlayerRepositoryProvider);
      if (wasSameSong) {
        _playLogTracker.reset();
        await audioRepo.seekTo(Duration.zero);
      }
      final resumeResult = await audioRepo.resume();
      if (resumeResult.isErr) {
        final err = resumeResult.when(ok: (_) => null, err: (e) => e);
        if (err is PlaybackFailure) {
          ref.read(playbackErrorProvider.notifier).state = err;
        }
      }
    }
  }

  Future<void> seekTo(Duration position) async {
    await ref.read(audioPlayerRepositoryProvider).seekTo(position);
  }

  Future<String?> toggleShuffle() async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return null;
    }
    final useCase = ShuffleQueueUseCase(ref.read(playbackRepositoryProvider));
    final result = await useCase.call((
      queueId: currentQueue.id,
      enable: !currentQueue.shuffleEnabled,
    ));
    if (result.isOk) {
      await _setQueueState(result.valueOrNull!);
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  Future<void> toggleRepeatMode() async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return;
    }
    final nextMode = switch (currentQueue.repeatMode) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
    await setRepeatMode(nextMode);
  }

  Future<void> setRepeatMode(RepeatMode mode) async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null || currentQueue.repeatMode == mode) {
      return;
    }
    final updated = currentQueue.withRepeatMode(mode);
    await ref.read(playbackRepositoryProvider).saveQueue(updated);
    await _setQueueState(updated);
  }

  Future<String?> reorderQueue(int oldIndex, int newIndex) async {
    final currentQueue = state.valueOrNull;
    if (currentQueue == null) {
      return null;
    }
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final useCase = ReorderQueueUseCase(ref.read(playbackRepositoryProvider));
    final result = await useCase.call((
      queueId: currentQueue.id,
      oldIndex: oldIndex,
      newIndex: newIndex,
    ));
    if (result.isOk) {
      await _setQueueState(result.valueOrNull!);
      return null;
    }
    return result.when(ok: (_) => null, err: (e) => e.message);
  }

  Future<void> setSleepTimer(Duration? duration) async {
    await ref.read(audioPlayerRepositoryProvider).setSleepTimer(duration);
  }

  Future<void> stop() async {
    _resetErrorTracking();
    _playLogTracker.reset();
    await ref.read(audioPlayerRepositoryProvider).stop();
    state = const AsyncData(null);
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/data/audio/nexo_audio_handler.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/playback_queue.dart';
import 'package:nexo/domain/entities/queue_source.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/queue_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:nexo/presentation/providers/playback_providers.dart';
import 'package:nexo/presentation/providers/repository_providers.dart';

import '../../domain/repositories/fakes/fake_audio_player_repository.dart';
import '../../domain/repositories/fakes/fake_playback_repository.dart';

Song _song(int id) {
  return Song.create(
    id: SongId(id),
    title: 'Title $id',
    trackArtistId: const ArtistId('artist-1'),
    duration: const Duration(minutes: 3),
    filePath: '/music/$id.mp3',
    format: AudioFormat.mp3,
    fileSizeBytes: 1000,
    dateAddedUtc: DateTime.utc(2026, 1, 1),
  ).valueOrNull!;
}

final class _NoopPlayerPort implements NexoAudioPlayerPort {
  final StreamController<Duration> _positionController =
      StreamController<Duration>.broadcast();
  final StreamController<Duration?> _durationController =
      StreamController<Duration?>.broadcast();
  final StreamController<bool> _playingController =
      StreamController<bool>.broadcast();
  final StreamController<void> _playbackEventController =
      StreamController<void>.broadcast();
  final StreamController<ja.ProcessingState> _processingStateController =
      StreamController<ja.ProcessingState>.broadcast();

  @override
  ja.ProcessingState get processingState => ja.ProcessingState.idle;
  @override
  bool get playing => false;
  @override
  Duration get position => Duration.zero;
  @override
  Duration get bufferedPosition => Duration.zero;
  @override
  double get speed => 1.0;
  @override
  Duration? get duration => null;

  @override
  Stream<Duration> get positionStream => _positionController.stream;
  @override
  Stream<Duration?> get durationStream => _durationController.stream;
  @override
  Stream<bool> get playingStream => _playingController.stream;
  @override
  Stream<void> get playbackEventStream => _playbackEventController.stream;
  @override
  Stream<ja.ProcessingState> get processingStateStream =>
      _processingStateController.stream;

  @override
  Future<Duration?> setFilePath(String filePath,
          {Duration? initialPosition}) async =>
      null;
  @override
  Future<Duration?> setClip({Duration? start, Duration? end}) async => null;
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<void> setPitch(double pitch) async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration? position) async {}
  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {
    await _positionController.close();
    await _durationController.close();
    await _playingController.close();
    await _playbackEventController.close();
    await _processingStateController.close();
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  Future<
      ({
        ProviderContainer container,
        FakePlaybackRepository playbackRepo,
        FakeAudioPlayerRepository audioRepo,
        NexoAudioHandler handler,
      })> createHarness({
    required int songCount,
    int currentIndex = 0,
    RepeatMode repeatMode = RepeatMode.off,
  }) async {
    final songs = List.generate(songCount, (i) => _song(i + 1));
    final queue = PlaybackQueue.create(
      id: const QueueId('q1'),
      songs: songs,
      currentIndex: currentIndex,
      repeatMode: repeatMode,
      source: const ManualQueueSource(),
    ).valueOrNull!;

    final playbackRepo = FakePlaybackRepository(initialQueues: [queue]);
    await playbackRepo.saveActiveSession(
      (activeQueueId: queue.id, position: Duration.zero),
    );
    final audioRepo = FakeAudioPlayerRepository();
    final handler = NexoAudioHandler.forTest(
      playerA: _NoopPlayerPort(),
      playerB: _NoopPlayerPort(),
    );
    handler.init();

    final container = ProviderContainer(
      overrides: [
        playbackRepositoryProvider.overrideWithValue(playbackRepo),
        audioPlayerRepositoryProvider.overrideWithValue(audioRepo),
        audioHandlerProvider.overrideWithValue(handler),
      ],
    );

    await container.read(playbackControllerProvider.future);
    return (
      container: container,
      playbackRepo: playbackRepo,
      audioRepo: audioRepo,
      handler: handler,
    );
  }

  Future<void> disposeHarness(
    ProviderContainer container,
    NexoAudioHandler handler,
  ) async {
    container.dispose();
    await handler.dispose();
  }

  group('PlaybackController ADR-002 error recovery (Option 5A)', () {
    test(
        'decodeError auto-skips via HandlePlaybackErrorUseCase, preserves full '
        'queue, and leaves playbackErrorProvider null', () async {
      final h = await createHarness(songCount: 3, currentIndex: 0);
      try {
        h.audioRepo.emitError(const PlaybackFailure(
          'corrupt track 1',
          reason: PlaybackFailureReason.decodeError,
        ));
        await pumpEventQueue();

        final current =
            h.container.read(playbackControllerProvider).valueOrNull!;
        expect(current.currentIndex, 1);
        expect(h.audioRepo.syncedQueue?.length, 3);
        expect(h.audioRepo.syncedIndex, 1);
        expect(h.audioRepo.isResumed, isTrue);
        expect(h.container.read(playbackErrorProvider), isNull);
      } finally {
        await disposeHarness(h.container, h.handler);
      }
    });

    test(
        'engineError stops playback immediately without skipping and surfaces '
        'failure on playbackErrorProvider', () async {
      final h = await createHarness(songCount: 3, currentIndex: 0);
      try {
        const failure = PlaybackFailure(
          'output device disconnected',
          reason: PlaybackFailureReason.engineError,
        );
        h.audioRepo.emitError(failure);
        await pumpEventQueue();

        final current =
            h.container.read(playbackControllerProvider).valueOrNull!;
        expect(current.currentIndex, 0);
        expect(h.audioRepo.isStopped, isTrue);
        expect(h.audioRepo.isResumed, isFalse);
        expect(h.container.read(playbackErrorProvider), failure);
      } finally {
        await disposeHarness(h.container, h.handler);
      }
    });

    test(
        'decodeError under RepeatMode.one stops immediately without looping '
        'and surfaces failure', () async {
      final h = await createHarness(
        songCount: 3,
        currentIndex: 0,
        repeatMode: RepeatMode.one,
      );
      try {
        const failure = PlaybackFailure(
          'bad track',
          reason: PlaybackFailureReason.decodeError,
        );
        h.audioRepo.emitError(failure);
        await pumpEventQueue();

        final current =
            h.container.read(playbackControllerProvider).valueOrNull!;
        expect(current.currentIndex, 0);
        expect(h.audioRepo.isStopped, isTrue);
        expect(h.audioRepo.isResumed, isFalse);
        expect(h.container.read(playbackErrorProvider), failure);
      } finally {
        await disposeHarness(h.container, h.handler);
      }
    });

    test(
        'circuit breaker trips after 5 consecutive decodeErrors in '
        'RepeatMode.all, stopping playback and surfacing error', () async {
      final h = await createHarness(
        songCount: 10,
        currentIndex: 0,
        repeatMode: RepeatMode.all,
      );
      try {
        h.audioRepo.failUpdateQueueWith = const PlaybackFailure(
          'corrupt track',
          reason: PlaybackFailureReason.decodeError,
        );

        h.audioRepo.emitError(const PlaybackFailure(
          'corrupt track',
          reason: PlaybackFailureReason.decodeError,
        ));
        await pumpEventQueue();

        expect(h.audioRepo.isStopped, isTrue);
        expect(
          h.container.read(playbackErrorProvider)?.reason,
          PlaybackFailureReason.decodeError,
        );
        final current =
            h.container.read(playbackControllerProvider).valueOrNull!;
        expect(current.currentIndex, 5);
      } finally {
        await disposeHarness(h.container, h.handler);
      }
    });

    test(
        'healthy playback (playingStream true) resets consecutive decode error '
        'counter', () async {
      final h = await createHarness(
        songCount: 10,
        currentIndex: 0,
        repeatMode: RepeatMode.all,
      );
      try {
        for (var i = 0; i < 4; i++) {
          h.audioRepo.emitError(const PlaybackFailure(
            'bad track',
            reason: PlaybackFailureReason.decodeError,
          ));
          await pumpEventQueue();
        }
        expect(
          h.container
              .read(playbackControllerProvider)
              .valueOrNull
              ?.currentIndex,
          4,
        );
        expect(h.audioRepo.isStopped, isFalse);

        h.audioRepo.emitPlaying(true);
        await pumpEventQueue();

        for (var i = 0; i < 4; i++) {
          h.audioRepo.emitError(const PlaybackFailure(
            'bad track',
            reason: PlaybackFailureReason.decodeError,
          ));
          await pumpEventQueue();
        }

        expect(
          h.container
              .read(playbackControllerProvider)
              .valueOrNull
              ?.currentIndex,
          8,
        );
        expect(h.audioRepo.isStopped, isFalse);
        expect(h.container.read(playbackErrorProvider), isNull);
      } finally {
        await disposeHarness(h.container, h.handler);
      }
    });

    test(
        'decodeError at last track with RepeatMode.off finishes queue, stops '
        'engine, and surfaces error', () async {
      final h = await createHarness(
        songCount: 2,
        currentIndex: 1,
        repeatMode: RepeatMode.off,
      );
      try {
        const failure = PlaybackFailure(
          'bad last track',
          reason: PlaybackFailureReason.decodeError,
        );
        h.audioRepo.emitError(failure);
        await pumpEventQueue();

        final current =
            h.container.read(playbackControllerProvider).valueOrNull!;
        expect(current.currentIndex, -1);
        expect(h.audioRepo.isStopped, isTrue);
        expect(h.container.read(playbackErrorProvider), failure);
      } finally {
        await disposeHarness(h.container, h.handler);
      }
    });
  });
}

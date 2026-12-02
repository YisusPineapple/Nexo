import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:nexo/data/audio/audio_player_repository_impl.dart';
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

PlaybackQueue _finishedQueue() {
  final active = PlaybackQueue.create(
    id: const QueueId('q1'),
    songs: [_song(1), _song(2)],
    currentIndex: 1,
    repeatMode: RepeatMode.off,
    source: const ManualQueueSource(),
  ).valueOrNull!;
  return active.withAdvancedToNext().valueOrNull!;
}

final class _IdleFakePlayerPort implements NexoAudioPlayerPort {
  final ja.ProcessingState _processingState = ja.ProcessingState.idle;
  final bool _playing = false;
  final Duration _position = Duration.zero;
  final Duration _bufferedPosition = Duration.zero;
  final double _speed = 1.0;
  Duration? _duration;

  int playCount = 0;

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
  ja.ProcessingState get processingState => _processingState;

  @override
  bool get playing => _playing;

  @override
  Duration get position => _position;

  @override
  Duration get bufferedPosition => _bufferedPosition;

  @override
  double get speed => _speed;

  @override
  Duration? get duration => _duration;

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
  Future<Duration?> setFilePath(
    String filePath, {
    Duration? initialPosition,
  }) async {
    return _duration;
  }

  @override
  Future<Duration?> setClip({
    Duration? start,
    Duration? end,
  }) async {
    return _duration;
  }

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> setPitch(double pitch) async {}

  @override
  Future<void> play() async {
    playCount++;
  }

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
        NexoAudioHandler handler,
        _IdleFakePlayerPort playerA,
        _IdleFakePlayerPort playerB,
      })> createHarness() async {
    final finished = _finishedQueue();
    final playbackRepo = FakePlaybackRepository(initialQueues: [finished]);
    await playbackRepo.saveActiveSession(
      (activeQueueId: finished.id, position: Duration.zero),
    );
    final playerA = _IdleFakePlayerPort();
    final playerB = _IdleFakePlayerPort();
    final handler = NexoAudioHandler.forTest(
      playerA: playerA,
      playerB: playerB,
    );
    handler.init();

    final container = ProviderContainer(
      overrides: [
        playbackRepositoryProvider.overrideWithValue(playbackRepo),
        audioHandlerProvider.overrideWithValue(handler),
        audioPlayerRepositoryProvider
            .overrideWithValue(AudioPlayerRepositoryImpl(handler)),
      ],
    );

    return (
      container: container,
      handler: handler,
      playerA: playerA,
      playerB: playerB,
    );
  }

  Future<void> disposeHarness(
    ProviderContainer container,
    NexoAudioHandler handler,
  ) async {
    container.dispose();
    await handler.dispose();
  }

  group('PlaybackController finished queue sync — end-to-end with real handler',
      () {
    test('build() restoring a finished queue syncs safely and stays ended',
        () async {
      final h = await createHarness();
      try {
        final restored =
            await h.container.read(playbackControllerProvider.future);
        expect(restored?.currentIndex, -1);

        await h.handler.play();
        expect(h.playerA.playCount, 0);
        expect(h.playerB.playCount, 0);
      } finally {
        await disposeHarness(h.container, h.handler);
      }
    });

    test('toggleShuffle() on a finished queue syncs safely and stays ended',
        () async {
      final h = await createHarness();
      try {
        await h.container.read(playbackControllerProvider.future);

        await h.container
            .read(playbackControllerProvider.notifier)
            .toggleShuffle();
        final current =
            h.container.read(playbackControllerProvider).valueOrNull;
        expect(current?.shuffleEnabled, isTrue);
        expect(current?.currentIndex, -1);

        await h.handler.play();
        expect(h.playerA.playCount, 0);
      } finally {
        await disposeHarness(h.container, h.handler);
      }
    });

    test('toggleRepeatMode() on a finished queue syncs safely and stays ended',
        () async {
      final h = await createHarness();
      try {
        await h.container.read(playbackControllerProvider.future);

        await h.container
            .read(playbackControllerProvider.notifier)
            .toggleRepeatMode();
        final current =
            h.container.read(playbackControllerProvider).valueOrNull;
        expect(current?.repeatMode, RepeatMode.all);
        expect(current?.currentIndex, -1);

        await h.handler.play();
        expect(h.playerA.playCount, 0);
      } finally {
        await disposeHarness(h.container, h.handler);
      }
    });

    test('reorderQueue() on a finished queue syncs safely and stays ended',
        () async {
      final h = await createHarness();
      try {
        await h.container.read(playbackControllerProvider.future);

        await h.container
            .read(playbackControllerProvider.notifier)
            .reorderQueue(0, 2);
        final current =
            h.container.read(playbackControllerProvider).valueOrNull;
        expect(current?.songs.map((s) => s.id.value).toList(), [2, 1]);
        expect(current?.currentIndex, -1);

        await h.handler.play();
        expect(h.playerA.playCount, 0);
      } finally {
        await disposeHarness(h.container, h.handler);
      }
    });
  });
}

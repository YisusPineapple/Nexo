import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:nexo/data/audio/nexo_audio_handler.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/crossfade_config.dart';
import 'package:nexo/domain/entities/playback_transition.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

Song _song(int id) {
  return Song.create(
    id: SongId(id),
    title: 'Title $id',
    trackArtistId: const ArtistId('artist-1'),
    duration: const Duration(seconds: 20),
    filePath: '/music/$id.mp3',
    format: AudioFormat.mp3,
    fileSizeBytes: 1000,
    dateAddedUtc: DateTime.utc(2026, 1, 1),
  ).valueOrNull!;
}

final class _TransitionFakePlayer implements NexoAudioPlayerPort {
  ja.ProcessingState _processingState = ja.ProcessingState.idle;
  bool _playing = false;
  Duration _position = Duration.zero;
  double _speed = 1.0;
  Duration? _duration;

  final List<String> loadedPaths = <String>[];
  String? loadedFilePath;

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
  Duration get bufferedPosition => Duration.zero;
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

  void emitPosition(Duration pos) {
    _position = pos;
    if (!_positionController.isClosed) {
      _positionController.add(pos);
    }
  }

  @override
  Future<Duration?> setFilePath(
    String filePath, {
    Duration? initialPosition,
  }) async {
    loadedPaths.add(filePath);
    loadedFilePath = filePath;
    _position = initialPosition ?? Duration.zero;
    _duration = const Duration(seconds: 20);
    _processingState = ja.ProcessingState.ready;
    return _duration;
  }

  @override
  Future<Duration?> setClip({Duration? start, Duration? end}) async =>
      _duration;
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
  }

  @override
  Future<void> setPitch(double pitch) async {}
  @override
  Future<void> play() async {
    _playing = true;
  }

  @override
  Future<void> pause() async {
    _playing = false;
  }

  @override
  Future<void> seek(Duration? position) async {
    _position = position ?? Duration.zero;
  }

  @override
  Future<void> stop() async {
    _playing = false;
    _processingState = ja.ProcessingState.idle;
  }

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

  group('NexoAudioHandler — transitionStream & deferred preload', () {
    test(
        'transitionStream emits active, paused, resumed, and idle across '
        'crossfade lifecycle', () async {
      final playerA = _TransitionFakePlayer();
      final playerB = _TransitionFakePlayer();
      final handler = NexoAudioHandler.forTest(
        playerA: playerA,
        playerB: playerB,
      )..init();
      addTearDown(handler.dispose);

      final events = <PlaybackTransitionState>[];
      final sub = handler.transitionStream.listen(events.add);
      addTearDown(sub.cancel);

      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue([_song(1), _song(2)], 0, RepeatMode.off);
      await handler.play();

      playerA.emitPosition(const Duration(milliseconds: 19600));
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(
        events,
        contains(
          const PlaybackTransitionState(
            isCrossfading: true,
            incomingTitle: 'Title 2',
            isPaused: false,
          ),
        ),
      );

      await handler.pause();
      await pumpEventQueue();
      expect(
        events.last,
        const PlaybackTransitionState(
          isCrossfading: true,
          incomingTitle: 'Title 2',
          isPaused: true,
        ),
      );

      await handler.play();
      await pumpEventQueue();
      expect(
        events.last,
        const PlaybackTransitionState(
          isCrossfading: true,
          incomingTitle: 'Title 2',
          isPaused: false,
        ),
      );

      handler.completeCrossfadeForTest();
      await pumpEventQueue();
      expect(events.last, PlaybackTransitionState.idle);
    });

    test('seek aborts crossfade and emits idle on transitionStream', () async {
      final playerA = _TransitionFakePlayer();
      final playerB = _TransitionFakePlayer();
      final handler = NexoAudioHandler.forTest(
        playerA: playerA,
        playerB: playerB,
      )..init();
      addTearDown(handler.dispose);

      final events = <PlaybackTransitionState>[];
      final sub = handler.transitionStream.listen(events.add);
      addTearDown(sub.cancel);

      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue([_song(1), _song(2)], 0, RepeatMode.off);
      await handler.play();
      playerA.emitPosition(const Duration(milliseconds: 19600));
      await pumpEventQueue();
      expect(events.last.isCrossfading, isTrue);

      await handler.seek(const Duration(seconds: 5));
      await pumpEventQueue();
      expect(events.last, PlaybackTransitionState.idle);
    });

    test(
        'deferred preloadDelayOverride skips immediate preload and cancels '
        'stale preload when queue advances before delay', () async {
      final playerA = _TransitionFakePlayer();
      final playerB = _TransitionFakePlayer();
      final handler = NexoAudioHandler.forTest(
        playerA: playerA,
        playerB: playerB,
        preloadDelayOverride: const Duration(milliseconds: 80),
      )..init();
      addTearDown(handler.dispose);

      final queue = [_song(1), _song(2), _song(3)];
      await handler.syncQueue(queue, 0, RepeatMode.off);
      await pumpEventQueue();

      expect(playerA.loadedFilePath, '/music/1.mp3');
      expect(playerB.loadedPaths, isEmpty);

      // Skip before the 80ms delay expires: Song 2 preload must be canceled.
      await handler.syncQueue(queue, 1, RepeatMode.off);
      await Future<void>.delayed(const Duration(milliseconds: 130));

      expect(playerA.loadedFilePath, '/music/2.mp3');
      expect(playerB.loadedPaths, ['/music/3.mp3']);
    });
  });
}

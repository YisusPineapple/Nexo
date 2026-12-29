import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:nexo/core/error/failures.dart';
import 'package:nexo/data/audio/audio_player_repository_impl.dart';
import 'package:nexo/data/audio/nexo_audio_handler.dart';
import 'package:nexo/domain/entities/app_preferences.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/crossfade_config.dart';
import 'package:nexo/domain/entities/item_interaction.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';
import 'package:nexo/domain/entities/silence_trim_points.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/album_id.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

Song _song(
  int id, {
  Duration duration = const Duration(seconds: 20),
  AudioFormat format = AudioFormat.mp3,
  AlbumId? albumId,
  int? trackNumber,
  int? discNumber,
  SilenceTrimPoints silenceTrim = SilenceTrimPoints.none,
}) {
  return Song.create(
    id: SongId(id),
    title: 'Title $id',
    trackArtistId: const ArtistId('artist-1'),
    albumId: albumId,
    trackNumber: trackNumber,
    discNumber: discNumber,
    duration: duration,
    filePath: '/music/$id.${format.name}',
    format: format,
    fileSizeBytes: 1000,
    silenceTrim: silenceTrim,
    dateAddedUtc: DateTime.utc(2026, 1, 1),
  ).valueOrNull!;
}

final class _FailingPlayHandler extends NexoAudioHandler {
  _FailingPlayHandler({
    required super.playerA,
    required super.playerB,
    required this.errorToThrow,
  }) : super.forTest();

  final Object errorToThrow;

  @override
  Future<void> play() async {
    await Future<void>.delayed(Duration.zero);
    throw errorToThrow;
  }
}

final class _FakeAudioPlayerPort implements NexoAudioPlayerPort {
  ja.ProcessingState _processingState = ja.ProcessingState.idle;
  bool _playing = false;
  Duration _position = Duration.zero;
  final Duration _bufferedPosition = Duration.zero;
  double _speed = 1.0;
  Duration? _duration;

  final Set<String> failPaths = <String>{};
  Object Function(String path)? failureFactory;
  Future<void> Function()? onBeforePause;

  final List<double> volumes = <double>[];
  int playCount = 0;
  int pauseCount = 0;
  int stopCount = 0;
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

  void emitPosition(Duration pos) {
    _position = pos;
    if (!_positionController.isClosed) {
      _positionController.add(pos);
    }
  }

  void emitProcessingState(ja.ProcessingState state) {
    _processingState = state;
    if (!_processingStateController.isClosed) {
      _processingStateController.add(state);
    }
  }

  void emitStreamError(Object error) {
    if (!_playbackEventController.isClosed) {
      _playbackEventController.addError(error);
    }
  }

  @override
  Future<Duration?> setFilePath(
    String filePath, {
    Duration? initialPosition,
  }) async {
    if (failPaths.contains(filePath)) {
      _processingState = ja.ProcessingState.idle;
      throw failureFactory?.call(filePath) ??
          PlaybackFailure(
            'UnrecognizedInputFormatException for $filePath',
            reason: PlaybackFailureReason.decodeError,
          );
    }
    loadedFilePath = filePath;
    _position = initialPosition ?? Duration.zero;
    _duration = const Duration(seconds: 20);
    _processingState = ja.ProcessingState.ready;
    if (!_durationController.isClosed) {
      _durationController.add(_duration);
    }
    if (!_processingStateController.isClosed) {
      _processingStateController.add(_processingState);
    }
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
  Future<void> setVolume(double volume) async {
    volumes.add(volume);
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
  }

  @override
  Future<void> setPitch(double pitch) async {}

  @override
  Future<void> play() async {
    playCount++;
    _playing = true;
    if (!_playingController.isClosed) {
      _playingController.add(true);
    }
  }

  @override
  Future<void> pause() async {
    pauseCount++;
    if (onBeforePause != null) {
      await onBeforePause!();
    }
    _playing = false;
    if (!_playingController.isClosed) {
      _playingController.add(false);
    }
  }

  @override
  Future<void> seek(Duration? position) async {
    _position = position ?? Duration.zero;
  }

  @override
  Future<void> stop() async {
    stopCount++;
    _playing = false;
    _processingState = ja.ProcessingState.idle;
    if (!_playingController.isClosed) {
      _playingController.add(false);
    }
    if (!_processingStateController.isClosed) {
      _processingStateController.add(_processingState);
    }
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

  group('NexoAudioHandler — syncQueue(-1), F2, and F7 tests', () {
    late _FakeAudioPlayerPort playerA;
    late _FakeAudioPlayerPort playerB;
    late NexoAudioHandler handler;

    setUp(() {
      playerA = _FakeAudioPlayerPort();
      playerB = _FakeAudioPlayerPort();
      handler = NexoAudioHandler.forTest(
        playerA: playerA,
        playerB: playerB,
      );
      handler.init();
    });

    tearDown(() async {
      await handler.dispose();
    });

    test(
        'syncQueue(-1) on cold start keeps _isEnded true without RangeError '
        'or reactivating playback', () async {
      await handler.syncQueue([_song(1), _song(2)], -1, RepeatMode.off);

      expect(playerA.playing, isFalse);
      expect(playerB.playing, isFalse);
      expect(handler.mediaItem.value, isNull);

      await handler.play();
      await handler.advanceToNext();
      await handler.advanceToPrevious();
      expect(playerA.playCount, 0);
      expect(playerB.playCount, 0);
    });

    test(
        'syncQueue(-1) after active playback stops active and preloaded '
        'players and keeps _isEnded true', () async {
      final songs = [_song(1), _song(2)];
      await handler.syncQueue(songs, 0, RepeatMode.off);
      await handler.play();
      expect(playerA.playing, isTrue);

      playerA.stopCount = 0;
      playerB.stopCount = 0;
      playerA.playCount = 0;
      playerB.playCount = 0;

      await handler.syncQueue(songs, -1, RepeatMode.off);

      expect(playerA.stopCount, 1);
      expect(playerB.stopCount, 1);
      expect(playerA.playing, isFalse);
      expect(playerB.playing, isFalse);

      await handler.play();
      await handler.advanceToNext();
      expect(playerA.playCount, 0);
      expect(playerB.playCount, 0);
    });

    test(
        'AudioPlayerRepositoryImpl.updateQueue with currentIndex = -1 '
        'returns Ok and preserves ended latch', () async {
      final repo = AudioPlayerRepositoryImpl(handler);
      final result = await repo.updateQueue(
        [_song(1), _song(2)],
        currentIndex: -1,
        repeatMode: RepeatMode.off,
      );

      expect(result.isOk, isTrue);
      await handler.play();
      expect(playerA.playCount, 0);
    });

    test(
        'syncQueue with out-of-bounds positive index keeps _isEnded true and '
        'does not reactivate playback without RangeError', () async {
      await handler.syncQueue([_song(1), _song(2)], 5, RepeatMode.off);

      expect(playerA.playing, isFalse);
      await handler.play();
      expect(playerA.playCount, 0);
    });

    test(
        'F2: switching RepeatMode.all -> RepeatMode.off during active '
        'crossfade on last track aborts crossfade cleanly without RangeError',
        () async {
      var endedCalls = 0;
      final advancedIndices = <int>[];
      handler.onQueueEnded = () {
        endedCalls++;
      };
      handler.onQueueAdvanced = advancedIndices.add;

      final songs = [_song(1), _song(2)];
      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue(songs, 1, RepeatMode.all);
      await handler.play();

      playerA.emitPosition(const Duration(milliseconds: 19880));
      await pumpEventQueue();
      expect(playerB.playCount, 1, reason: 'Crossfade must have started.');

      playerA.stopCount = 0;

      await handler.syncQueue(songs, 1, RepeatMode.off);

      await Future<void>.delayed(const Duration(milliseconds: 220));

      expect(endedCalls, 0);
      expect(advancedIndices, isEmpty);
      expect(
        playerA.stopCount,
        0,
        reason: 'Active outgoing track must not be stopped mid-track.',
      );
      expect(playerA.volumes.last, 1.0);
    });

    test(
        'F2 variant: switching RepeatMode.all -> RepeatMode.one during '
        'active crossfade aborts crossfade without silencing active player',
        () async {
      final songs = [_song(1), _song(2)];
      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue(songs, 1, RepeatMode.all);
      await handler.play();

      playerA.emitPosition(const Duration(milliseconds: 19880));
      await pumpEventQueue();
      expect(playerB.playCount, 1, reason: 'Crossfade must have started.');

      playerA.stopCount = 0;

      await handler.syncQueue(songs, 1, RepeatMode.one);
      await Future<void>.delayed(const Duration(milliseconds: 220));

      expect(
        playerA.stopCount,
        0,
        reason: 'Active track must keep playing until natural completion.',
      );
      expect(playerA.volumes.last, 1.0);
      expect(playerB.playing, isFalse);
    });

    test(
        'F2 defensive guard: completeCrossfadeForTest on last track with '
        'RepeatMode.off latches _isEnded once without RangeError', () async {
      var endedCalls = 0;
      handler.onQueueEnded = () {
        endedCalls++;
      };

      await handler.syncQueue([_song(1), _song(2)], 1, RepeatMode.off);
      handler.completeCrossfadeForTest();
      handler.completeCrossfadeForTest();

      expect(endedCalls, 1);
      await handler.play();
      expect(playerA.playCount, 0);
    });

    test('F7: stale completed event from inactive player is ignored', () async {
      var endedCalls = 0;
      final advancedIndices = <int>[];
      handler.onQueueEnded = () {
        endedCalls++;
      };
      handler.onQueueAdvanced = advancedIndices.add;

      await handler.syncQueue([_song(1), _song(2)], 0, RepeatMode.off);
      await handler.play();

      playerB.emitProcessingState(ja.ProcessingState.completed);
      await pumpEventQueue();

      expect(endedCalls, 0);
      expect(advancedIndices, isEmpty);
      expect(playerA.playing, isTrue);
    });
  });

  group('NexoAudioHandler — ADR-002 / T7 failure isolation & crossfade rules',
      () {
    late _FakeAudioPlayerPort playerA;
    late _FakeAudioPlayerPort playerB;
    late NexoAudioHandler handler;

    setUp(() {
      playerA = _FakeAudioPlayerPort();
      playerB = _FakeAudioPlayerPort();
      handler = NexoAudioHandler.forTest(
        playerA: playerA,
        playerB: playerB,
      );
      handler.init();
    });

    tearDown(() async {
      await handler.dispose();
    });

    test(
        'Decision 1: syncQueue isolates failed preload on _inactivePlayer '
        'without aborting valid active track or emitting errorStream',
        () async {
      playerB.failPaths.add('/music/2.mp3');
      final errors = <PlaybackFailure>[];
      final sub = handler.errorStream.listen(errors.add);
      addTearDown(sub.cancel);

      final repo = AudioPlayerRepositoryImpl(handler);
      final result = await repo.updateQueue(
        [_song(1), _song(2)],
        currentIndex: 0,
        repeatMode: RepeatMode.off,
      );
      await pumpEventQueue();

      expect(result.isOk, isTrue);
      expect(playerA.loadedFilePath, '/music/1.mp3');
      expect(playerA.processingState, ja.ProcessingState.ready);
      expect(playerB.processingState, ja.ProcessingState.idle);
      expect(errors, isEmpty);
    });

    test(
        'Decision 1: updateQueue still fails with PlaybackFailure when '
        'active track itself fails to decode', () async {
      playerA.failPaths.add('/music/1.mp3');

      final repo = AudioPlayerRepositoryImpl(handler);
      final result = await repo.updateQueue(
        [_song(1), _song(2)],
        currentIndex: 0,
        repeatMode: RepeatMode.off,
      );

      expect(result.isErr, isTrue);
      final failure = result.when(ok: (_) => null, err: (e) => e);
      expect(failure, isA<PlaybackFailure>());
      expect(
        (failure as PlaybackFailure).reason,
        PlaybackFailureReason.decodeError,
      );
    });

    test(
        'Decision 1 + Decision 5: advanceToNext into failed-preload idle slot '
        'attempts on-demand load and emits decodeError on errorStream',
        () async {
      playerB.failPaths.add('/music/2.mp3');
      final errors = <PlaybackFailure>[];
      final advanced = <int>[];
      final sub = handler.errorStream.listen(errors.add);
      addTearDown(sub.cancel);
      handler.onQueueAdvanced = advanced.add;

      await handler
          .syncQueue([_song(1), _song(2), _song(3)], 0, RepeatMode.off);
      await handler.play();

      await handler.advanceToNext();
      await pumpEventQueue();

      expect(advanced, [1]);
      expect(errors, hasLength(1));
      expect(errors.single.reason, PlaybackFailureReason.decodeError);
      expect(playerA.playing, isFalse);
      expect(playerB.playing, isFalse);
    });

    test(
        'Decision 5: active player stream error emits onto errorStream while '
        'active and is ignored when ended', () async {
      final errors = <PlaybackFailure>[];
      final sub = handler.errorStream.listen(errors.add);
      addTearDown(sub.cancel);

      await handler.syncQueue([_song(1)], 0, RepeatMode.off);
      await handler.play();

      playerA.emitStreamError(const FormatException('corrupt audio frame'));
      await pumpEventQueue();

      expect(errors, hasLength(1));
      expect(errors.single.reason, PlaybackFailureReason.decodeError);

      await handler.stop();
      playerA.emitStreamError(const FormatException('late error after stop'));
      await pumpEventQueue();

      expect(errors, hasLength(1));
    });

    test(
        'Decision 4: seek during active crossfade stops inactive player so it '
        'never plays silently, seeks active, and re-preloads', () async {
      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue([_song(1), _song(2)], 0, RepeatMode.off);
      await handler.play();

      playerA.emitPosition(const Duration(milliseconds: 19880));
      await pumpEventQueue();
      expect(playerB.playing, isTrue);

      playerB.stopCount = 0;

      await handler.seek(const Duration(seconds: 5));

      expect(playerB.stopCount, greaterThanOrEqualTo(1));
      expect(playerB.playing, isFalse);
      expect(playerB.position, Duration.zero);
      expect(playerB.volumes.last, 0.0);
      expect(playerA.position, const Duration(seconds: 5));
      expect(playerA.volumes.last, 1.0);
    });

    test(
        'Decision 4: advanceToNext during active crossfade stops outgoing '
        'player and starts target track from zero', () async {
      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue(
        [_song(1), _song(2), _song(3)],
        0,
        RepeatMode.off,
      );
      await handler.play();

      playerA.emitPosition(const Duration(milliseconds: 19880));
      await pumpEventQueue();
      expect(playerB.playing, isTrue);

      await handler.advanceToNext();
      await pumpEventQueue();

      expect(playerA.playing, isFalse);
      expect(playerB.playing, isTrue);
      expect(playerB.position, Duration.zero);
      expect(playerB.volumes.last, 1.0);
      expect(playerA.loadedFilePath, '/music/3.mp3');
      expect(playerA.volumes.last, 0.0);
    });

    test(
        'Pause during active crossfade freezes both players even if '
        'positionStream emits mid-pause', () async {
      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue([_song(1), _song(2)], 0, RepeatMode.off);
      await handler.play();

      playerA.emitPosition(const Duration(milliseconds: 19880));
      await pumpEventQueue();
      expect(playerA.playing, isTrue);
      expect(playerB.playing, isTrue);

      playerA.onBeforePause = () async {
        playerA.emitPosition(const Duration(milliseconds: 19910));
        await pumpEventQueue();
      };

      await handler.pause();
      await pumpEventQueue();

      expect(playerA.playing, isFalse);
      expect(playerB.playing, isFalse);
      expect(playerA.playCount, 1);
      expect(playerB.playCount, 1);
    });

    test(
        'positionStream tick after pause during crossfade does not re-trigger '
        'crossfade or resume either player', () async {
      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue([_song(1), _song(2)], 0, RepeatMode.off);
      await handler.play();

      playerA.emitPosition(const Duration(milliseconds: 19880));
      await pumpEventQueue();
      expect(playerB.playing, isTrue);

      await handler.pause();
      playerA.emitPosition(const Duration(milliseconds: 19930));
      await pumpEventQueue();

      expect(playerA.playing, isFalse);
      expect(playerB.playing, isFalse);
      expect(playerA.playCount, 1);
      expect(playerB.playCount, 1);
    });

    test(
        'Paso B: unsupported format (eac3) on _inactivePlayer isolates '
        'preload without aborting valid active track', () async {
      handler.setUnsupportedFormats(const {AudioFormat.eac3});
      final errors = <PlaybackFailure>[];
      final sub = handler.errorStream.listen(errors.add);
      addTearDown(sub.cancel);

      final repo = AudioPlayerRepositoryImpl(handler);
      final result = await repo.updateQueue(
        [
          _song(1, format: AudioFormat.mp3),
          _song(2, format: AudioFormat.eac3),
        ],
        currentIndex: 0,
        repeatMode: RepeatMode.off,
      );
      await pumpEventQueue();

      expect(result.isOk, isTrue);
      expect(playerA.loadedFilePath, '/music/1.mp3');
      expect(playerB.loadedFilePath, isNull);
      expect(playerB.processingState, ja.ProcessingState.idle);
      expect(errors, isEmpty);
    });

    test(
        'Paso B: advancing into unsupported eac3 track emits decodeError on '
        'errorStream instead of playing silence', () async {
      handler.setUnsupportedFormats(const {AudioFormat.eac3});
      final errors = <PlaybackFailure>[];
      final sub = handler.errorStream.listen(errors.add);
      addTearDown(sub.cancel);

      await handler.syncQueue(
        [
          _song(1, format: AudioFormat.mp3),
          _song(2, format: AudioFormat.eac3),
          _song(3, format: AudioFormat.flac),
        ],
        0,
        RepeatMode.off,
      );
      await handler.play();

      await handler.advanceToNext();
      await pumpEventQueue();

      expect(errors, hasLength(1));
      expect(errors.single.reason, PlaybackFailureReason.decodeError);
      expect(playerB.playCount, 0);
      expect(playerA.playing, isFalse);
      expect(playerB.playing, isFalse);
    });

    test(
        'Paso B: updateQueue returns PlaybackFailure(decodeError) when active '
        'track has unsupported format (ac4)', () async {
      handler.setUnsupportedFormats(const {AudioFormat.ac4});

      final repo = AudioPlayerRepositoryImpl(handler);
      final result = await repo.updateQueue(
        [_song(1, format: AudioFormat.ac4)],
        currentIndex: 0,
        repeatMode: RepeatMode.off,
      );

      expect(result.isErr, isTrue);
      final failure = result.when(ok: (_) => null, err: (e) => e);
      expect(failure, isA<PlaybackFailure>());
      expect(
        (failure as PlaybackFailure).reason,
        PlaybackFailureReason.decodeError,
      );
      expect(playerA.loadedFilePath, isNull);
    });

    test(
        'T7 Container: compatibilityChecker returning false on container '
        'format (aac) isolates preload on _inactivePlayer', () async {
      handler.setCompatibilityChecker((path, format) async {
        return !path.contains('unsupported_inner');
      });

      final errors = <PlaybackFailure>[];
      final sub = handler.errorStream.listen(errors.add);
      addTearDown(sub.cancel);

      final s1 = _song(1, format: AudioFormat.mp3);
      final s2 = Song.create(
        id: const SongId(2),
        title: 'M4A with EAC3',
        trackArtistId: const ArtistId('Artist'),
        duration: const Duration(seconds: 20),
        filePath: '/music/unsupported_inner.m4a',
        format: AudioFormat.aac,
        fileSizeBytes: 1000,
        dateAddedUtc: DateTime.utc(2026, 1, 1),
      ).valueOrNull!;

      final repo = AudioPlayerRepositoryImpl(handler);
      final result = await repo.updateQueue(
        [s1, s2],
        currentIndex: 0,
        repeatMode: RepeatMode.off,
      );
      await pumpEventQueue();

      expect(result.isOk, isTrue);
      expect(playerA.loadedFilePath, '/music/1.mp3');
      expect(playerB.loadedFilePath, isNull);
      expect(playerB.processingState, ja.ProcessingState.idle);
      expect(errors, isEmpty);
    });

    test(
        'T7 Container: advancing into container with unsupported inner track '
        'emits decodeError on errorStream instead of playing silence',
        () async {
      handler.setCompatibilityChecker((path, format) async {
        return !path.contains('unsupported_inner');
      });

      final errors = <PlaybackFailure>[];
      final sub = handler.errorStream.listen(errors.add);
      addTearDown(sub.cancel);

      final s1 = _song(1, format: AudioFormat.mp3);
      final s2 = Song.create(
        id: const SongId(2),
        title: 'M4A with EAC3',
        trackArtistId: const ArtistId('Artist'),
        duration: const Duration(seconds: 20),
        filePath: '/music/unsupported_inner.m4a',
        format: AudioFormat.aac,
        fileSizeBytes: 1000,
        dateAddedUtc: DateTime.utc(2026, 1, 1),
      ).valueOrNull!;
      final s3 = _song(3, format: AudioFormat.flac);

      await handler.syncQueue([s1, s2, s3], 0, RepeatMode.off);
      await handler.play();

      await handler.advanceToNext();
      await pumpEventQueue();

      expect(errors, hasLength(1));
      expect(errors.single.reason, PlaybackFailureReason.decodeError);
      expect(
        errors.single.message,
        contains('Audio track codec inside "unsupported_inner.m4a"'),
      );
      expect(playerB.playCount, 0);
      expect(playerA.playing, isFalse);
      expect(playerB.playing, isFalse);
    });

    test(
        'T7 Container: updateQueue returns PlaybackFailure(decodeError) when '
        'active container track has unsupported inner codec', () async {
      handler.setCompatibilityChecker((path, format) async {
        return false;
      });

      final badContainer = Song.create(
        id: const SongId(1),
        title: 'Bad Container',
        trackArtistId: const ArtistId('Artist'),
        duration: const Duration(seconds: 20),
        filePath: '/music/track.m4a',
        format: AudioFormat.aac,
        fileSizeBytes: 1000,
        dateAddedUtc: DateTime.utc(2026, 1, 1),
      ).valueOrNull!;

      final repo = AudioPlayerRepositoryImpl(handler);
      final result = await repo.updateQueue(
        [badContainer],
        currentIndex: 0,
        repeatMode: RepeatMode.off,
      );

      expect(result.isErr, isTrue);
      final failure = result.when(ok: (_) => null, err: (e) => e);
      expect(failure, isA<PlaybackFailure>());
      expect(
        (failure as PlaybackFailure).reason,
        PlaybackFailureReason.decodeError,
      );
      expect(playerA.loadedFilePath, isNull);
    });
  });

  group(
      'NexoAudioHandler — Phase 1B.1 crossfade progress, resume, speed '
      '& silenceTrim', () {
    late _FakeAudioPlayerPort playerA;
    late _FakeAudioPlayerPort playerB;
    late NexoAudioHandler handler;

    setUp(() {
      playerA = _FakeAudioPlayerPort();
      playerB = _FakeAudioPlayerPort();
      handler = NexoAudioHandler.forTest(
        playerA: playerA,
        playerB: playerB,
      );
      handler.init();
    });

    tearDown(() async {
      await handler.dispose();
    });

    test(
        'completeCrossfade resets _crossfadeProgress so pausing before the '
        'first tick of the next crossfade freezes at 0.0 instead of 1.0',
        () async {
      final advanced = <int>[];
      handler.onQueueAdvanced = advanced.add;
      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue(
        [_song(1), _song(2), _song(3)],
        0,
        RepeatMode.off,
      );
      await handler.play();

      playerA.emitPosition(const Duration(milliseconds: 19600));
      await pumpEventQueue();
      handler.completeCrossfadeForTest();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(advanced, [1]);
      expect(handler.crossfadeProgressForTest, 0.0);
      expect(handler.crossfadeTotalDurationForTest, Duration.zero);

      playerB.emitPosition(const Duration(milliseconds: 19600));
      await handler.pause();

      expect(handler.frozenProgressForTest, 0.0);
      expect(advanced, [1]);
    });

    test(
        'pausing after >= 1 tick and resuming with play() completes using the '
        'remaining fade duration instead of stretching to full config duration',
        () async {
      final advanced = <int>[];
      handler.onQueueAdvanced = advanced.add;
      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue([_song(1), _song(2)], 0, RepeatMode.off);
      await handler.play();

      playerA.emitPosition(const Duration(milliseconds: 19600));
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await handler.pause();

      expect(handler.frozenProgressForTest, greaterThan(0.0));
      expect(handler.frozenProgressForTest, lessThan(1.0));
      expect(
        handler.crossfadeTotalDurationForTest,
        const Duration(milliseconds: 400),
      );
      expect(playerA.playing, isFalse);
      expect(playerB.playing, isFalse);

      await handler.play();
      expect(playerA.playing, isTrue);
      expect(playerB.playing, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 520));
      expect(advanced, [1]);
    });

    test(
        'crossfade progress scales with playback speed (2.0x completes faster '
        'than wall-clock remaining track time)', () async {
      final advanced = <int>[];
      handler.onQueueAdvanced = advanced.add;
      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 4),
        ).valueOrNull!,
      );

      await handler.syncQueue([_song(1), _song(2)], 0, RepeatMode.off);
      await handler.setSpeed(2.0);
      await handler.play();

      playerA.emitPosition(const Duration(milliseconds: 19000));
      await pumpEventQueue();
      expect(playerB.speed, 2.0);

      // 1000 ms track-time at 2.0x should complete in ~500 ms wall-clock.
      await Future<void>.delayed(const Duration(milliseconds: 750));
      expect(advanced, [1]);
    });

    test(
        'unpopulated silenceTrim keeps consecutive album tracks gapless in '
        'intelligent/autoMix modes and falls back conservatively otherwise',
        () async {
      final albumTracks = [
        _song(
          1,
          duration: const Duration(seconds: 30),
          albumId: const AlbumId('album-1'),
          discNumber: 1,
          trackNumber: 1,
        ),
        _song(
          2,
          duration: const Duration(seconds: 30),
          albumId: const AlbumId('album-1'),
          discNumber: 1,
          trackNumber: 2,
        ),
      ];

      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.intelligent,
          duration: const Duration(seconds: 4),
          isAutoDuration: true,
        ).valueOrNull!,
      );
      await handler.syncQueue(albumTracks, 0, RepeatMode.off);
      expect(handler.getActualCrossfadeDurationForTest(), Duration.zero);

      handler.setCrossfadeConfig(
        CrossfadeConfig.create(
          mode: CrossfadeMode.autoMix,
          duration: const Duration(seconds: 4),
          isAutoDuration: true,
        ).valueOrNull!,
      );
      expect(handler.getActualCrossfadeDurationForTest(), Duration.zero);

      final mixedTracks = [
        _song(
          10,
          duration: const Duration(seconds: 30),
          albumId: const AlbumId('album-1'),
        ),
        _song(
          11,
          duration: const Duration(seconds: 30),
          albumId: const AlbumId('album-2'),
        ),
      ];
      await handler.syncQueue(mixedTracks, 0, RepeatMode.off);
      expect(
        handler.getActualCrossfadeDurationForTest(),
        const Duration(seconds: 4),
      );

      final analyzedTracks = [
        _song(
          20,
          duration: const Duration(seconds: 30),
          albumId: const AlbumId('album-1'),
          silenceTrim: const SilenceTrimPoints(
            leadingSilenceMs: 0,
            trailingSilenceMs: 200,
          ),
        ),
        _song(
          21,
          duration: const Duration(seconds: 30),
          albumId: const AlbumId('album-2'),
          silenceTrim: const SilenceTrimPoints(
            leadingSilenceMs: 100,
            trailingSilenceMs: 0,
          ),
        ),
      ];
      await handler.syncQueue(analyzedTracks, 0, RepeatMode.off);
      expect(
        handler.getActualCrossfadeDurationForTest(),
        const Duration(seconds: 8),
      );
    });
  });

  group('NexoAudioHandler — Phase 2 notification controls & onTaskRemoved', () {
    late _FakeAudioPlayerPort playerA;
    late _FakeAudioPlayerPort playerB;
    late NexoAudioHandler handler;

    setUp(() {
      playerA = _FakeAudioPlayerPort();
      playerB = _FakeAudioPlayerPort();
      handler = NexoAudioHandler.forTest(
        playerA: playerA,
        playerB: playerB,
      );
      handler.init();
    });

    tearDown(() async {
      await handler.dispose();
    });

    test(
        'default notification places Like on far left, Repeat on far right, '
        'and keeps compact indices on transport controls', () async {
      final initialState = handler.playbackState.value;
      expect(initialState.controls, hasLength(5));
      expect(
        initialState.controls[0].customAction?.name,
        NexoAudioHandler.actionLike,
      );
      expect(initialState.controls[0].androidIcon, 'drawable/ic_notif_like');
      expect(initialState.controls[1], MediaControl.skipToPrevious);
      expect(initialState.controls[2], MediaControl.play);
      expect(initialState.controls[3], MediaControl.skipToNext);
      expect(
        initialState.controls[4].customAction?.name,
        NexoAudioHandler.actionRepeat,
      );
      expect(initialState.controls[4].androidIcon, 'drawable/ic_notif_repeat');
      expect(initialState.androidCompactActionIndices, [1, 2, 3]);

      await handler.syncQueue([_song(1), _song(2)], 0, RepeatMode.all);
      await handler.play();
      await pumpEventQueue();

      final playingState = handler.playbackState.value;
      expect(playingState.controls[2], MediaControl.pause);
      expect(
        playingState.controls[4].androidIcon,
        'drawable/ic_notif_repeat_all',
      );
      expect(playingState.repeatMode, AudioServiceRepeatMode.all);
      expect(playingState.androidCompactActionIndices, [1, 2, 3]);
    });

    test(
        'setNotificationPreferences updates extra buttons live and recalculates '
        'compact action indices', () async {
      handler.setNotificationPreferences(
        AppPreferences.defaults.copyWith(
          notificationShowLike: false,
          notificationShowDislike: false,
          notificationShowShuffle: false,
          notificationShowRepeat: false,
          notificationShowClose: false,
        ),
      );

      final minimalState = handler.playbackState.value;
      expect(minimalState.controls, [
        MediaControl.skipToPrevious,
        MediaControl.play,
        MediaControl.skipToNext,
      ]);
      expect(minimalState.androidCompactActionIndices, [0, 1, 2]);

      handler.setNotificationPreferences(
        AppPreferences.defaults.copyWith(
          notificationShowLike: true,
          notificationShowDislike: true,
          notificationShowShuffle: true,
          notificationShowRepeat: true,
          notificationShowClose: true,
        ),
      );

      final fullState = handler.playbackState.value;
      expect(fullState.controls, hasLength(8));
      expect(
        fullState.controls.map((c) => c.customAction?.name).toList(),
        [
          NexoAudioHandler.actionLike,
          NexoAudioHandler.actionDislike,
          null,
          null,
          null,
          NexoAudioHandler.actionShuffle,
          NexoAudioHandler.actionRepeat,
          NexoAudioHandler.actionClose,
        ],
      );
      expect(fullState.controls[2], MediaControl.skipToPrevious);
      expect(fullState.controls[3], MediaControl.play);
      expect(fullState.controls[4], MediaControl.skipToNext);
      expect(fullState.androidCompactActionIndices, [2, 3, 4]);
    });

    test(
        'interaction, shuffle, and repeat changes update icons and '
        'PlaybackState flags live', () async {
      handler.setNotificationPreferences(
        AppPreferences.defaults.copyWith(
          notificationShowLike: true,
          notificationShowDislike: true,
          notificationShowShuffle: true,
          notificationShowRepeat: true,
        ),
      );

      handler.setCurrentSongInteraction(InteractionType.like);
      var state = handler.playbackState.value;
      expect(state.controls[0].androidIcon, 'drawable/ic_notif_like_filled');
      expect(state.controls[0].label, 'Unlike');
      expect(state.controls[1].androidIcon, 'drawable/ic_notif_dislike');

      handler.setCurrentSongInteraction(InteractionType.dislike);
      state = handler.playbackState.value;
      expect(state.controls[0].androidIcon, 'drawable/ic_notif_like');
      expect(
        state.controls[1].androidIcon,
        'drawable/ic_notif_dislike_filled',
      );
      expect(state.controls[1].label, 'Remove Dislike');

      handler.setShuffleEnabled(true);
      state = handler.playbackState.value;
      expect(state.controls[5].androidIcon, 'drawable/ic_notif_shuffle_on');
      expect(state.controls[5].label, 'Shuffle On');
      expect(state.shuffleMode, AudioServiceShuffleMode.all);

      await handler.syncQueue([_song(1)], 0, RepeatMode.one);
      state = handler.playbackState.value;
      expect(state.controls[6].androidIcon, 'drawable/ic_notif_repeat_one');
      expect(state.controls[6].label, 'Repeat One');
      expect(state.repeatMode, AudioServiceRepeatMode.one);
    });

    test(
        'customAction and standard transport repeat/shuffle setters invoke '
        'registered callbacks and close falls back to stop', () async {
      var likeCalls = 0;
      var dislikeCalls = 0;
      var shuffleCalls = 0;
      var cycleRepeatCalls = 0;
      RepeatMode? explicitRepeat;
      var closeCalls = 0;

      handler.onToggleLike = () => likeCalls++;
      handler.onToggleDislike = () => dislikeCalls++;
      handler.onToggleShuffle = () => shuffleCalls++;
      handler.onCycleRepeat = () => cycleRepeatCalls++;
      handler.onSetRepeatMode = (mode) => explicitRepeat = mode;
      handler.onCloseRequested = () => closeCalls++;

      await handler.customAction(NexoAudioHandler.actionLike);
      await handler.customAction(NexoAudioHandler.actionDislike);
      await handler.customAction(NexoAudioHandler.actionShuffle);
      await handler.customAction(NexoAudioHandler.actionRepeat);
      await handler.customAction(NexoAudioHandler.actionClose);

      expect(likeCalls, 1);
      expect(dislikeCalls, 1);
      expect(shuffleCalls, 1);
      expect(cycleRepeatCalls, 1);
      expect(closeCalls, 1);

      await handler.setRepeatMode(AudioServiceRepeatMode.one);
      expect(explicitRepeat, RepeatMode.one);

      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      expect(shuffleCalls, 2);

      // Without an onCloseRequested callback, actionClose stops playback.
      handler.onCloseRequested = null;
      await handler.syncQueue([_song(1)], 0, RepeatMode.off);
      await handler.play();
      await handler.customAction(NexoAudioHandler.actionClose);

      expect(playerA.playing, isFalse);
      expect(playerA.stopCount, greaterThanOrEqualTo(1));
    });

    test('onTaskRemoved respects stopOnTaskRemoved preference', () async {
      await handler.syncQueue([_song(1)], 0, RepeatMode.off);
      await handler.play();
      playerA.stopCount = 0;

      // Default (false): keeps playback alive when cleared from recents.
      await handler.onTaskRemoved();
      expect(playerA.playing, isTrue);
      expect(playerA.stopCount, 0);

      // Enabled (true): stops playback and latches ended.
      handler.setNotificationPreferences(
        AppPreferences.defaults.copyWith(stopOnTaskRemoved: true),
      );
      await handler.onTaskRemoved();
      expect(playerA.playing, isFalse);
      expect(playerA.stopCount, 1);

      final playsBefore = playerA.playCount;
      await handler.play();
      expect(playerA.playCount, playsBefore);
    });
  });

  group('AudioPlayerRepositoryImpl.resume error propagation', () {
    test('returns Err(PlaybackFailure) when handler.play throws asynchronously',
        () async {
      final failingHandler = _FailingPlayHandler(
        playerA: _FakeAudioPlayerPort(),
        playerB: _FakeAudioPlayerPort(),
        errorToThrow: StateError('audio focus failure'),
      );
      addTearDown(failingHandler.dispose);
      final repo = AudioPlayerRepositoryImpl(failingHandler);

      final result = await repo.resume();

      expect(result.isErr, isTrue);
      final failure = result.when(ok: (_) => null, err: (e) => e);
      expect(failure, isA<PlaybackFailure>());
      expect(
        (failure as PlaybackFailure).reason,
        PlaybackFailureReason.engineError,
      );
    });

    test('preserves PlaybackFailure thrown asynchronously by handler.play',
        () async {
      final failingHandler = _FailingPlayHandler(
        playerA: _FakeAudioPlayerPort(),
        playerB: _FakeAudioPlayerPort(),
        errorToThrow: const PlaybackFailure(
          'decode failed',
          reason: PlaybackFailureReason.decodeError,
        ),
      );
      addTearDown(failingHandler.dispose);
      final repo = AudioPlayerRepositoryImpl(failingHandler);

      final result = await repo.resume();

      expect(result.isErr, isTrue);
      final failure = result.when(ok: (_) => null, err: (e) => e);
      expect(failure, isA<PlaybackFailure>());
      expect(
        (failure as PlaybackFailure).reason,
        PlaybackFailureReason.decodeError,
      );
      expect(failure.message, 'decode failed');
    });
  });
}

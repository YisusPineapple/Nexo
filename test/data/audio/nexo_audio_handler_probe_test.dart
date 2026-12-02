import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/data/audio/nexo_audio_handler.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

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

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('NexoAudioHandler real-instance regression checks', () {
    NexoAudioHandler? handler;

    tearDown(() async {
      if (handler != null) {
        try {
          await handler!.dispose();
        } catch (_) {
          // Ignore platform-channel dispose errors when plugins are absent.
        }
        handler = null;
      }
    });

    test('NexoAudioHandler can be instantiated, initialized, and disposed',
        () async {
      handler = NexoAudioHandler();
      handler!.init();

      expect(handler!.playbackState.value.playing, isFalse);

      await handler!.dispose();
      handler = null;
    });

    test(
        'syncQueue(-1) on real NexoAudioHandler completes safely without '
        'RangeError', () async {
      handler = NexoAudioHandler();
      handler!.init();

      await expectLater(
        handler!.syncQueue([_song(1), _song(2)], -1, RepeatMode.off),
        completes,
      );
    });

    test(
        'syncQueue with out-of-bounds positive index on real NexoAudioHandler '
        'completes safely without RangeError', () async {
      handler = NexoAudioHandler();
      handler!.init();

      await expectLater(
        handler!.syncQueue([_song(1), _song(2)], 5, RepeatMode.off),
        completes,
      );
    });
  });
}

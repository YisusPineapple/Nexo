import 'package:flutter_test/flutter_test.dart';

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/local/mappers/playback_queue_mapper.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/playback_queue.dart';
import 'package:nexo/domain/entities/queue_source.dart';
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
  const mapper = PlaybackQueueMapper();

  test('toEntity rebuilds an unshuffled queue from row + current songs', () {
    const row = PlaybackQueueRow(
      id: 'q1',
      currentIndex: 1,
      repeatMode: RepeatMode.all,
      source: ManualQueueSource(),
      shuffleEnabled: false,
      preShuffleCurrentIndex: null,
      positionMs: 15000,
      name: 'Road Trip',
      isLocked: true,
      allowDuplicates: false,
      albumStraightThrough: true,
      autoplayEnabled: true,
      transitionRule: QueueTransitionRule.gapless,
    );
    final songs = [_song(1), _song(2), _song(3)];

    final result = mapper.toEntity(row: row, currentSongs: songs);

    expect(result.isOk, isTrue);
    final queue = result.valueOrNull!;
    expect(queue.songs, songs);
    expect(queue.currentIndex, 1);
    expect(queue.repeatMode, RepeatMode.all);
    expect(queue.shuffleEnabled, isFalse);
    expect(queue.position, const Duration(milliseconds: 15000));
    expect(queue.name, 'Road Trip');
    expect(queue.isLocked, isTrue);
    expect(queue.allowDuplicates, isFalse);
    expect(queue.albumStraightThrough, isTrue);
    expect(queue.autoplayEnabled, isTrue);
    expect(queue.transitionRule, QueueTransitionRule.gapless);
  });

  test(
      'toEntity rebuilds a shuffled queue with its exact pre-shuffle '
      'snapshot and Multi-Queue metadata', () {
    const row = PlaybackQueueRow(
      id: 'q1',
      currentIndex: 2,
      repeatMode: RepeatMode.off,
      source: ManualQueueSource(),
      shuffleEnabled: true,
      preShuffleCurrentIndex: 0,
      positionMs: 45000,
      name: 'Favorites',
      isLocked: false,
      allowDuplicates: false,
      albumStraightThrough: false,
      autoplayEnabled: true,
      transitionRule: QueueTransitionRule.crossfade,
    );
    final a = _song(1);
    final b = _song(2);
    final c = _song(3);

    final result = mapper.toEntity(
      row: row,
      currentSongs: [c, a, b],
      preShuffleSongs: [a, b, c],
    );

    expect(result.isOk, isTrue);
    final queue = result.valueOrNull!;
    expect(queue.songs.map((s) => s.id.value), [3, 1, 2]);
    expect(queue.currentIndex, 2);
    expect(queue.shuffleEnabled, isTrue);
    expect(queue.position, const Duration(milliseconds: 45000));
    expect(queue.name, 'Favorites');
    expect(queue.allowDuplicates, isFalse);
    expect(queue.autoplayEnabled, isTrue);
    expect(queue.transitionRule, QueueTransitionRule.crossfade);

    final restored = queue.withShuffleDisabled();
    expect(restored.songs.map((s) => s.id.value), [1, 2, 3]);
    expect(restored.currentIndex, 0);
  });

  test('toQueueSongCompanions flattens current and preShuffle lists', () {
    final a = _song(1);
    final b = _song(2);
    final queue = mapper
        .toEntity(
          row: const PlaybackQueueRow(
            id: 'q1',
            currentIndex: 0,
            repeatMode: RepeatMode.off,
            source: ManualQueueSource(),
            shuffleEnabled: false,
            preShuffleCurrentIndex: null,
            positionMs: 0,
            name: null,
            isLocked: false,
            allowDuplicates: true,
            albumStraightThrough: false,
            autoplayEnabled: false,
            transitionRule: QueueTransitionRule.inheritGlobal,
          ),
          currentSongs: [a, b],
        )
        .valueOrNull!
        .withShuffleEnabled(shuffled: [b, a], newCurrentIndex: 1)
        .valueOrNull!;

    final companions = mapper.toQueueSongCompanions(queue);

    expect(companions.length, 4);
    expect(
      companions.where((c) => c.listKind.value == 'current').length,
      2,
    );
    expect(
      companions.where((c) => c.listKind.value == 'preShuffle').length,
      2,
    );
  });
}

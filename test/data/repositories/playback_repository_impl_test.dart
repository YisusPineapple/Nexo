import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nexo/core/error/failures.dart';
import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/local/mappers/song_mapper.dart';
import 'package:nexo/data/repositories/playback_repository_impl.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/crossfade_config.dart';
import 'package:nexo/domain/entities/playback_queue.dart';
import 'package:nexo/domain/entities/playback_settings.dart';
import 'package:nexo/domain/entities/playback_speed.dart';
import 'package:nexo/domain/entities/queue_source.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/queue_id.dart';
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
  late AppDatabase db;
  late PlaybackRepositoryImpl repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = PlaybackRepositoryImpl(db);

    const mapper = SongMapper();
    for (final id in [1, 2, 3]) {
      final companion = mapper.toCompanion(_song(id));
      await db.into(db.songs).insert(
            companion.copyWith(id: const Value.absent()),
          );
    }
  });

  tearDown(() async {
    await db.close();
  });

  Future<Song> persistedSong(int pathId) async {
    final row = await (db.select(db.songs)
          ..where((t) => t.filePath.equals('/music/$pathId.mp3')))
        .getSingle();
    return const SongMapper().toEntity(row).valueOrNull!;
  }

  group('Queue persistence', () {
    test(
        'saveQueue then getQueue round-trips an unshuffled queue with position',
        () async {
      final a = await persistedSong(1);
      final b = await persistedSong(2);
      final c = await persistedSong(3);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a, b, c],
        currentIndex: 1,
        source: const ManualQueueSource(),
        position: const Duration(seconds: 45),
      ).valueOrNull!;

      await repo.saveQueue(queue);
      final result = await repo.getQueue(const QueueId('q1'));

      expect(result.isOk, isTrue);
      expect(result.valueOrNull?.songs.length, 3);
      expect(result.valueOrNull?.currentIndex, 1);
      expect(result.valueOrNull?.position, const Duration(seconds: 45));
    });

    test(
        'saveQueue round-trips Multi-Queue overhaul rules and metadata in '
        'getQueue and getQueueSummaries', () async {
      final a = await persistedSong(1);
      final b = await persistedSong(2);
      final queue = PlaybackQueue.create(
        id: const QueueId('q_rules'),
        songs: [a, b],
        currentIndex: 0,
        source: const ManualQueueSource(),
        name: 'Night Drive',
        isLocked: true,
        allowDuplicates: false,
        albumStraightThrough: true,
        autoplayEnabled: true,
        transitionRule: QueueTransitionRule.gapless,
      ).valueOrNull!;

      await repo.saveQueue(queue);

      final hydrated =
          (await repo.getQueue(const QueueId('q_rules'))).valueOrNull!;
      expect(hydrated.name, 'Night Drive');
      expect(hydrated.isLocked, isTrue);
      expect(hydrated.allowDuplicates, isFalse);
      expect(hydrated.albumStraightThrough, isTrue);
      expect(hydrated.autoplayEnabled, isTrue);
      expect(hydrated.transitionRule, QueueTransitionRule.gapless);

      final summaries = (await repo.getQueueSummaries()).valueOrNull!;
      final summary = summaries.singleWhere((s) => s.id.value == 'q_rules');
      expect(summary.name, 'Night Drive');
      expect(summary.isLocked, isTrue);
      expect(summary.allowDuplicates, isFalse);
      expect(summary.albumStraightThrough, isTrue);
      expect(summary.autoplayEnabled, isTrue);
      expect(summary.transitionRule, QueueTransitionRule.gapless);
    });

    test(
        'getQueueSummaries returns lightweight metadata and counts only '
        'current list entries', () async {
      final a = await persistedSong(1);
      final b = await persistedSong(2);
      final c = await persistedSong(3);

      final q1 = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a, b, a],
        currentIndex: 1,
        source: const ManualQueueSource(),
        position: const Duration(seconds: 12),
      ).valueOrNull!;

      final q2 = PlaybackQueue.create(
        id: const QueueId('q2'),
        songs: [a, b, c],
        currentIndex: 0,
        source: const ArtistQueueSource(
          artistId: ArtistId('artist-1'),
          artistName: 'Artist 1',
        ),
      ).valueOrNull!.withShuffleEnabled(
          shuffled: [c, b, a], newCurrentIndex: 2).valueOrNull!;

      await repo.saveQueue(q1);
      await repo.saveQueue(q2);

      final result = await repo.getQueueSummaries();
      expect(result.isOk, isTrue);

      final byId = {for (final s in result.valueOrNull!) s.id.value: s};
      expect(byId.keys, containsAll(const ['q1', 'q2']));
      expect(byId['q1']?.songCount, 3);
      expect(byId['q1']?.currentIndex, 1);
      expect(byId['q1']?.position, const Duration(seconds: 12));
      expect(byId['q2']?.songCount, 3);
      expect(byId['q2']?.shuffleEnabled, isTrue);
      expect(
        byId['q2']?.source,
        const ArtistQueueSource(
          artistId: ArtistId('artist-1'),
          artistName: 'Artist 1',
        ),
      );
    });

    test('updateQueuePosition updates only the positionMs column', () async {
      final a = await persistedSong(1);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      await repo.saveQueue(queue);
      final updateResult = await repo.updateQueuePosition(
        const QueueId('q1'),
        const Duration(seconds: 99),
      );

      expect(updateResult.isOk, isTrue);

      final fetched = (await repo.getQueue(const QueueId('q1'))).valueOrNull!;
      expect(fetched.position, const Duration(seconds: 99));
    });

    test('updateQueuePosition on missing queue returns NotFoundFailure',
        () async {
      final result = await repo.updateQueuePosition(
        const QueueId('missing'),
        const Duration(seconds: 10),
      );

      expect(result.isErr, isTrue);
      expect(
          result.when(ok: (_) => null, err: (e) => e), isA<NotFoundFailure>());
    });

    test(
        'preserves a duplicated song at distinct positions through a full round-trip',
        () async {
      final a = await persistedSong(1);
      final b = await persistedSong(2);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a, b, a],
        currentIndex: 2,
        source: const ManualQueueSource(),
      ).valueOrNull!;

      await repo.saveQueue(queue);
      final result = await repo.getQueue(const QueueId('q1'));

      expect(result.valueOrNull?.songs.length, 3);
      expect(result.valueOrNull?.currentIndex, 2);
    });

    test(
        'round-trips a shuffled queue including its exact pre-shuffle snapshot',
        () async {
      final a = await persistedSong(1);
      final b = await persistedSong(2);
      final c = await persistedSong(3);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a, b, c],
        currentIndex: 1,
        source: const ManualQueueSource(),
      ).valueOrNull!.withShuffleEnabled(
          shuffled: [c, a, b], newCurrentIndex: 1).valueOrNull!;

      await repo.saveQueue(queue);
      final restored = (await repo.getQueue(const QueueId('q1'))).valueOrNull!;

      expect(restored.songs.length, 3);
      expect(restored.shuffleEnabled, isTrue);

      final unshuffled = restored.withShuffleDisabled();
      expect(unshuffled.songs.map((s) => s.id.value),
          [a.id.value, b.id.value, c.id.value]);
      expect(unshuffled.currentIndex, 1);
    });

    test('getQueue returns NotFoundFailure for a missing id', () async {
      final result = await repo.getQueue(const QueueId('missing'));
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<NotFoundFailure>(),
      );
    });

    test('deleteQueue removes a queue so a later getQueue fails', () async {
      final a = await persistedSong(1);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a],
        source: const ManualQueueSource(),
      ).valueOrNull!;
      await repo.saveQueue(queue);

      expect((await repo.deleteQueue(const QueueId('q1'))).isOk, isTrue);
      expect((await repo.getQueue(const QueueId('q1'))).isErr, isTrue);
    });

    test('deleteQueue on a missing id returns NotFoundFailure', () async {
      final result = await repo.deleteQueue(const QueueId('missing'));
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<NotFoundFailure>(),
      );
    });
  });

  group('PlaybackSettings persistence', () {
    test('getPlaybackSettings defaults when nothing was ever saved', () async {
      final result = await repo.getPlaybackSettings();
      expect(result.valueOrNull, PlaybackSettings.defaults);
    });

    test('savePlaybackSettings then getPlaybackSettings round-trips', () async {
      final settings = PlaybackSettings(
        crossfade: CrossfadeConfig.create(
          mode: CrossfadeMode.fixed,
          duration: const Duration(seconds: 6),
        ).valueOrNull!,
        speed: PlaybackSpeed.create(multiplier: 1.25).valueOrNull!,
      );

      await repo.savePlaybackSettings(settings);
      final result = await repo.getPlaybackSettings();

      expect(result.valueOrNull?.speed.multiplier, 1.25);
      expect(
        result.valueOrNull?.crossfade.duration,
        const Duration(seconds: 6),
      );
    });
  });

  group('Active session persistence', () {
    test('getLastSession is Ok(null) before anything is saved', () async {
      final result = await repo.getLastSession();
      expect(result.isOk, isTrue);
      expect(result.valueOrNull, isNull);
    });

    test('saveActiveSession makes the session retrievable', () async {
      await repo.saveActiveSession(
        (
          activeQueueId: const QueueId('q1'),
          position: const Duration(seconds: 42),
        ),
      );
      final result = await repo.getLastSession();
      expect(result.valueOrNull?.activeQueueId, const QueueId('q1'));
      expect(result.valueOrNull?.position, const Duration(seconds: 42));
    });
  });

  group('Contract Hardening (Result Err on DB failure)', () {
    test('saveQueue returns Err(UnexpectedFailure) when the DB is closed',
        () async {
      final a = await persistedSong(1);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a],
        source: const ManualQueueSource(),
      ).valueOrNull!;

      await db.close();

      final result = await repo.saveQueue(queue);

      expect(result.isErr, isTrue,
          reason: 'saveQueue must return Err, not throw, when the DB fails.');
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });

    test('getQueue returns Err(UnexpectedFailure) when the DB is closed',
        () async {
      await db.close();
      final result = await repo.getQueue(const QueueId('q1'));

      expect(result.isErr, isTrue,
          reason: 'getQueue must return Err, not throw, when the DB fails.');
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });

    test(
        'getQueueSummaries returns Err(UnexpectedFailure) when the DB is closed',
        () async {
      await db.close();
      final result = await repo.getQueueSummaries();

      expect(
        result.isErr,
        isTrue,
        reason:
            'getQueueSummaries must return Err, not throw, when the DB fails.',
      );
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });

    test('getAllQueues returns Err(UnexpectedFailure) when the DB is closed',
        () async {
      await db.close();
      final result = await repo.getAllQueues();

      expect(result.isErr, isTrue,
          reason:
              'getAllQueues must return Err, not throw, when the DB fails.');
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });

    test('deleteQueue returns Err(UnexpectedFailure) when the DB is closed',
        () async {
      final a = await persistedSong(1);
      final queue = PlaybackQueue.create(
        id: const QueueId('q1'),
        songs: [a],
        source: const ManualQueueSource(),
      ).valueOrNull!;
      await repo.saveQueue(queue);

      await db.close();
      final result = await repo.deleteQueue(const QueueId('q1'));

      expect(result.isErr, isTrue,
          reason: 'deleteQueue must return Err, not throw, when the DB fails.');
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });

    test(
        'savePlaybackSettings returns Err(UnexpectedFailure) when the DB is closed',
        () async {
      await db.close();
      final result = await repo.savePlaybackSettings(PlaybackSettings.defaults);

      expect(result.isErr, isTrue);
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });

    test('getLastSession returns Err(UnexpectedFailure) when the DB is closed',
        () async {
      await db.close();
      final result = await repo.getLastSession();

      expect(result.isErr, isTrue);
      expect(
        result.when(ok: (_) => null, err: (e) => e),
        isA<UnexpectedFailure>(),
      );
    });
  });
}

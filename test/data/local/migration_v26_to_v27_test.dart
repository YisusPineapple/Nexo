import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/playback_repository_impl.dart';
import 'package:nexo/domain/entities/playback_queue.dart';
import 'package:nexo/domain/entities/queue_source.dart';
import 'package:nexo/domain/entities/repeat_mode.dart';

const _v26PlaybackQueuesDdl = '''
CREATE TABLE playback_queues (
  id TEXT NOT NULL PRIMARY KEY,
  current_index INTEGER NOT NULL,
  repeat_mode TEXT NOT NULL,
  source TEXT NOT NULL,
  shuffle_enabled INTEGER NOT NULL DEFAULT 0 CHECK (shuffle_enabled IN (0, 1)),
  pre_shuffle_current_index INTEGER,
  position_ms INTEGER NOT NULL DEFAULT 0
);
''';

const _v26QueueSongsDdl = '''
CREATE TABLE queue_songs (
  queue_id TEXT NOT NULL,
  list_kind TEXT NOT NULL,
  position INTEGER NOT NULL,
  song_id INTEGER NOT NULL,
  PRIMARY KEY (queue_id, list_kind, position)
);
''';

Future<int> _readSchemaVersion(AppDatabase db) async {
  final row = await db.customSelect('PRAGMA user_version').getSingle();
  return row.data['user_version'] as int;
}

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nexo_migration_v27_test_');
    dbFile = File(p.join(tempDir.path, 'nexo.sqlite'));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('Schema 27 — Multi-Queue rules & metadata in playback_queues', () {
    test('fresh install (onCreate) sets schema 27 with all new columns',
        () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 27);

        final cols =
            await db.customSelect('PRAGMA table_info(playback_queues)').get();
        final colNames = cols.map((r) => r.data['name'] as String).toSet();
        expect(
          colNames,
          containsAll(const [
            'name',
            'is_locked',
            'allow_duplicates',
            'album_straight_through',
            'autoplay_enabled',
            'transition_rule',
          ]),
        );
      } finally {
        await db.close();
      }
    });

    test(
        'v26 -> v27 preserves existing queues & queue_songs and backfills '
        'Multi-Queue defaults', () async {
      final raw = sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute(_v26PlaybackQueuesDdl);
        raw.execute(_v26QueueSongsDdl);
        raw.execute('''
          INSERT INTO playback_queues (
            id, current_index, repeat_mode, source, shuffle_enabled,
            pre_shuffle_current_index, position_ms
          ) VALUES (
            'q1', 1, 'all', '{"type":"manual"}', 0,
            NULL, 12500
          );
        ''');
        raw.execute('''
          INSERT INTO queue_songs (queue_id, list_kind, position, song_id)
          VALUES ('q1', 'current', 0, 10), ('q1', 'current', 1, 20);
        ''');
        raw.execute('PRAGMA user_version = 26;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 27);

        final repo = PlaybackRepositoryImpl(db);
        final summaries = (await repo.getQueueSummaries()).valueOrNull!;
        expect(summaries, hasLength(1));

        final q = summaries.single;
        expect(q.id.value, 'q1');
        expect(q.currentIndex, 1);
        expect(q.repeatMode, RepeatMode.all);
        expect(q.source, const ManualQueueSource());
        expect(q.position, const Duration(milliseconds: 12500));
        expect(q.songCount, 2);

        expect(q.name, isNull);
        expect(q.isLocked, isFalse);
        expect(q.allowDuplicates, isTrue);
        expect(q.albumStraightThrough, isFalse);
        expect(q.autoplayEnabled, isFalse);
        expect(q.transitionRule, QueueTransitionRule.inheritGlobal);
      } finally {
        await db.close();
      }
    });
  });
}

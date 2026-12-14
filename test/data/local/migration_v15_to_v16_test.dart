import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:nexo/data/local/app_database.dart';

const _expectedIndexes = [
  'idx_songs_title_lower',
  'idx_songs_artist_lower',
  'idx_songs_album_lower',
  'idx_songs_year',
  'idx_songs_duration',
  'idx_songs_date_added',
];

Future<Set<String>> _readSortIndexNames(AppDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT name FROM sqlite_master "
        "WHERE type = 'index' AND name IN "
        "('idx_songs_title_lower', 'idx_songs_artist_lower', "
        "'idx_songs_album_lower', 'idx_songs_year', "
        "'idx_songs_duration', 'idx_songs_date_added')",
      )
      .get();
  return rows.map((r) => r.data['name'] as String).toSet();
}

Future<int> _readSchemaVersion(AppDatabase db) async {
  final row = await db.customSelect('PRAGMA user_version').getSingle();
  return row.data['user_version'] as int;
}

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nexo_migration_v16_test_');
    dbFile = File(p.join(tempDir.path, 'nexo.sqlite'));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('Schema 16 — fresh install (onCreate path)', () {
    test('creates every sort index on a new DB', () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();

        final version = await _readSchemaVersion(db);
        expect(version, 18);

        final indexes = await _readSortIndexNames(db);
        expect(indexes, containsAll(_expectedIndexes));
      } finally {
        await db.close();
      }
    });

    test('the sort indexes are actually used by the planner (EXPLAIN)',
        () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();

        for (var i = 0; i < 20; i++) {
          await db.customStatement(
            'INSERT INTO songs ('
            '  title, track_artist_id, album_id, duration_ms, file_path, '
            '  format, file_size_bytes, genre_names, date_added_utc_ms'
            ') VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [
              'Title ${i.toString().padLeft(3, '0')}',
              'Artist $i',
              'Album $i',
              1000 + i,
              '/music/s${i.toString().padLeft(3, '0')}.mp3',
              'mp3',
              100,
              '',
              0,
            ],
          );
        }
        await db.customStatement('ANALYZE;');

        final plan = await db
            .customSelect(
              'EXPLAIN QUERY PLAN '
              'SELECT * FROM songs ORDER BY LOWER(title) ASC LIMIT 50 OFFSET 10',
            )
            .get();
        final detail =
            plan.map((r) => r.data['detail'] as String? ?? '').join(' | ');
        expect(detail.toLowerCase(), contains('idx_songs_title_lower'));
      } finally {
        await db.close();
      }
    });
  });

  group('Schema 16 — migration from v15 (onUpgrade path)', () {
    test('v15 → v16 recreates the sort indexes when they were missing',
        () async {
      {
        final db = AppDatabase(openConnection(dbFile));
        try {
          await db.customSelect('SELECT 1').get();
          expect(await _readSchemaVersion(db), 18);

          await db
              .customStatement('DROP INDEX IF EXISTS idx_songs_title_lower;');
          await db
              .customStatement('DROP INDEX IF EXISTS idx_songs_artist_lower;');
          await db
              .customStatement('DROP INDEX IF EXISTS idx_songs_album_lower;');
          await db.customStatement('DROP INDEX IF EXISTS idx_songs_year;');
          await db.customStatement('DROP INDEX IF EXISTS idx_songs_duration;');
          await db
              .customStatement('DROP INDEX IF EXISTS idx_songs_date_added;');

          final afterDrop = await _readSortIndexNames(db);
          expect(afterDrop, isEmpty);

          await db.customStatement('PRAGMA user_version = 15;');
          expect(await _readSchemaVersion(db), 15);
        } finally {
          await db.close();
        }
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();

        final version = await _readSchemaVersion(db);
        expect(version, 18);

        final indexes = await _readSortIndexNames(db);
        expect(indexes, containsAll(_expectedIndexes));
      } finally {
        await db.close();
      }
    });

    test('re-running the migration is idempotent (IF NOT EXISTS honored)',
        () async {
      {
        final db = AppDatabase(openConnection(dbFile));
        try {
          await db.customSelect('SELECT 1').get();
        } finally {
          await db.close();
        }
      }

      for (var pass = 0; pass < 2; pass++) {
        final db = AppDatabase(openConnection(dbFile));
        try {
          await db.customSelect('SELECT 1').get();
          await db.customStatement('PRAGMA user_version = 15;');
        } finally {
          await db.close();
        }
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 18);

        final indexes = await _readSortIndexNames(db);
        expect(indexes, containsAll(_expectedIndexes));
      } finally {
        await db.close();
      }
    });
  });

  group('Schema 16 — schema-15 migration test file is not affected', () {
    test('the v14 → v15 test file remains valid (spot-check the seed shape)',
        () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();

        await db.customStatement(
          'INSERT INTO songs ('
          '  title, track_artist_id, album_id, duration_ms, file_path, '
          '  format, file_size_bytes, genre_names, date_added_utc_ms'
          ') VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            'T',
            'A',
            'Al',
            1000,
            '/music/t.mp3',
            'mp3',
            100,
            '',
            0,
          ],
        );

        expect(
          () => db.customStatement(
            'INSERT INTO songs ('
            '  title, track_artist_id, album_id, duration_ms, file_path, '
            '  format, file_size_bytes, genre_names, date_added_utc_ms'
            ') VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [
              'U',
              'B',
              'Bl',
              1000,
              '/music/t.mp3',
              'mp3',
              100,
              '',
              0,
            ],
          ),
          throwsA(anything),
        );
      } finally {
        await db.close();
      }
    });
  });
}

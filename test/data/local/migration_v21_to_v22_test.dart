import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:nexo/data/local/app_database.dart';

const _v21HistoryDdl = '''
CREATE TABLE songs (
  id INTEGER NOT NULL PRIMARY KEY,
  title TEXT NOT NULL,
  track_artist_id TEXT NOT NULL,
  album_artist_id TEXT,
  album_id TEXT,
  track_number INTEGER,
  disc_number INTEGER,
  duration_ms INTEGER NOT NULL,
  file_path TEXT NOT NULL UNIQUE,
  format TEXT NOT NULL,
  file_size_bytes INTEGER NOT NULL,
  genre_names TEXT NOT NULL,
  year INTEGER,
  cover_art_path TEXT,
  leading_silence_ms INTEGER NOT NULL DEFAULT 0,
  trailing_silence_ms INTEGER NOT NULL DEFAULT 0,
  replay_gain_track_db REAL,
  replay_gain_album_db REAL,
  date_added_utc_ms INTEGER NOT NULL,
  is_missing INTEGER NOT NULL DEFAULT 0 CHECK (is_missing IN (0, 1)),
  lyric_offset_ms INTEGER NOT NULL DEFAULT 0,
  has_no_cover INTEGER NOT NULL DEFAULT 0 CHECK (has_no_cover IN (0, 1)),
  section_key TEXT NOT NULL DEFAULT '#',
  file_modified_utc_ms INTEGER NOT NULL DEFAULT 0,
  track_total INTEGER,
  disc_total INTEGER,
  composer TEXT,
  publisher TEXT,
  copyright TEXT,
  isrc TEXT,
  upc TEXT,
  comment TEXT,
  is_explicit INTEGER CHECK (is_explicit IN (0, 1))
);

CREATE TABLE playback_history (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  song_id INTEGER NOT NULL REFERENCES songs (id),
  timestamp_utc_ms INTEGER NOT NULL
);
''';

Future<int> _readSchemaVersion(AppDatabase db) async {
  final row = await db.customSelect('PRAGMA user_version').getSingle();
  return row.data['user_version'] as int;
}

Future<Set<String>> _readHistoryIndexNames(AppDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'index' "
        "AND tbl_name = 'playback_history'",
      )
      .get();
  return rows.map((r) => r.data['name'] as String).toSet();
}

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nexo_migration_v22_test_');
    dbFile = File(p.join(tempDir.path, 'nexo.sqlite'));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('Schema 22 — playback_history indexes', () {
    test('fresh install (onCreate) creates both playback_history indexes',
        () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), db.schemaVersion);

        final indexes = await _readHistoryIndexNames(db);
        expect(
          indexes,
          containsAll(const [
            'idx_playback_history_song_id',
            'idx_playback_history_timestamp',
          ]),
        );
      } finally {
        await db.close();
      }
    });

    test(
        'v21 -> current adds indexes, preserves history rows, and planner uses '
        'them in EXPLAIN QUERY PLAN', () async {
      final raw = sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute(_v21HistoryDdl);
        for (var i = 1; i <= 20; i++) {
          raw.execute(
            'INSERT INTO playback_history (song_id, timestamp_utc_ms) '
            'VALUES (?, ?)',
            [i % 5 + 1, 1700000000000 + i * 1000],
          );
        }
        raw.execute('PRAGMA user_version = 21;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), db.schemaVersion);

        final indexes = await _readHistoryIndexNames(db);
        expect(
          indexes,
          containsAll(const [
            'idx_playback_history_song_id',
            'idx_playback_history_timestamp',
          ]),
        );

        final countRow = await db
            .customSelect('SELECT COUNT(*) AS n FROM playback_history')
            .getSingle();
        expect(countRow.data['n'], 20);

        final bySongPlan = await db
            .customSelect(
              'EXPLAIN QUERY PLAN '
              'SELECT * FROM playback_history WHERE song_id = 2',
            )
            .get();
        final bySongDetail =
            bySongPlan.map((r) => r.data['detail'] as String? ?? '').join(' ');
        expect(bySongDetail.toLowerCase(),
            contains('idx_playback_history_song_id'));

        final byTimePlan = await db
            .customSelect(
              'EXPLAIN QUERY PLAN '
              'SELECT * FROM playback_history ORDER BY timestamp_utc_ms DESC '
              'LIMIT 10',
            )
            .get();
        final byTimeDetail =
            byTimePlan.map((r) => r.data['detail'] as String? ?? '').join(' ');
        expect(byTimeDetail.toLowerCase(),
            contains('idx_playback_history_timestamp'));
      } finally {
        await db.close();
      }
    });
  });
}

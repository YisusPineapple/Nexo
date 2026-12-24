import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:nexo/data/local/app_database.dart';

const _v17SongsDdl = '''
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
  section_key TEXT NOT NULL DEFAULT '#'
);
''';

Future<int> _readSchemaVersion(AppDatabase db) async {
  final row = await db.customSelect('PRAGMA user_version').getSingle();
  return row.data['user_version'] as int;
}

Future<Set<String>> _readSongColumns(AppDatabase db) async {
  final rows = await db.customSelect('PRAGMA table_info(songs)').get();
  return rows.map((r) => r.data['name'] as String).toSet();
}

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nexo_migration_v18_test_');
    dbFile = File(p.join(tempDir.path, 'nexo.sqlite'));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('Schema 18 — incremental mtime + extended metadata columns', () {
    test(
        'fresh install (onCreate) creates v19 schema with all v18 song columns',
        () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 19);

        final cols = await _readSongColumns(db);
        expect(
          cols,
          containsAll(const [
            'file_modified_utc_ms',
            'track_total',
            'disc_total',
            'composer',
            'publisher',
            'copyright',
            'isrc',
            'upc',
            'comment',
            'is_explicit',
          ]),
        );
      } finally {
        await db.close();
      }
    });

    test(
        'v17 -> v18 migration adds all 10 columns, defaults '
        'file_modified_utc_ms to 0, and preserves existing song rows',
        () async {
      final raw = sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute(_v17SongsDdl);
        raw.execute('''
          INSERT INTO songs (
            id, title, track_artist_id, album_id, duration_ms, file_path,
            format, file_size_bytes, genre_names, date_added_utc_ms,
            cover_art_path, lyric_offset_ms
          ) VALUES (
            7, 'Existing Track', 'Existing Artist', 'Existing Album', 180000,
            '/music/existing.flac', 'flac', 123456, 'Ambient', 1700000000000,
            '/covers/abc.jpg', 350
          );
        ''');
        raw.execute('PRAGMA user_version = 17;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 19);

        final cols = await _readSongColumns(db);
        expect(
          cols,
          containsAll(const [
            'file_modified_utc_ms',
            'track_total',
            'disc_total',
            'composer',
            'publisher',
            'copyright',
            'isrc',
            'upc',
            'comment',
            'is_explicit',
          ]),
        );

        final row = await db
            .customSelect('SELECT * FROM songs WHERE id = 7')
            .getSingle();
        expect(row.data['title'], 'Existing Track');
        expect(row.data['cover_art_path'], '/covers/abc.jpg');
        expect(row.data['lyric_offset_ms'], 350);
        expect(row.data['file_modified_utc_ms'], 0);
        expect(row.data['composer'], isNull);
        expect(row.data['isrc'], isNull);
      } finally {
        await db.close();
      }
    });
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:nexo/data/local/app_database.dart';

Future<int> _readSchemaVersion(AppDatabase db) async {
  final row = await db.customSelect('PRAGMA user_version').getSingle();
  return row.data['user_version'] as int;
}

Future<void> _insertSong(
  AppDatabase db, {
  required String filePath,
  required String? coverArtPath,
  required bool hasNoCover,
}) async {
  await db.customStatement(
    'INSERT INTO songs ('
    '  title, track_artist_id, album_id, duration_ms, file_path, '
    '  format, file_size_bytes, genre_names, date_added_utc_ms, '
    '  cover_art_path, has_no_cover'
    ') VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      'T',
      'artist',
      'album',
      1000,
      filePath,
      'mp3',
      100,
      '',
      0,
      coverArtPath,
      hasNoCover ? 1 : 0,
    ],
  );
}

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nexo_migration_v17_test_');
    dbFile = File(p.join(tempDir.path, 'nexo.sqlite'));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('Schema 17 — cover art cache invalidation', () {
    test(
        'nulls cover_art_path and resets has_no_cover for every row that '
        'had a non-null cover path', () async {
      {
        final db = AppDatabase(openConnection(dbFile));
        try {
          await db.customSelect('SELECT 1').get();
          expect(await _readSchemaVersion(db), 19);

          await _insertSong(
            db,
            filePath: '/music/a.mp3',
            coverArtPath: '/covers/deadbeef.jpg',
            hasNoCover: false,
          );
          await _insertSong(
            db,
            filePath: '/music/b.mp3',
            coverArtPath: '/covers/cafebabe.jpg',
            hasNoCover: false,
          );
          await _insertSong(
            db,
            filePath: '/music/c.mp3',
            coverArtPath: null,
            hasNoCover: false,
          );

          await db.customStatement('PRAGMA user_version = 16;');
          expect(await _readSchemaVersion(db), 16);
        } finally {
          await db.close();
        }
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 19);

        final rows = await db
            .customSelect(
              'SELECT file_path, cover_art_path, has_no_cover FROM songs '
              'ORDER BY file_path',
            )
            .get();

        expect(rows.length, 3);
        for (final row in rows) {
          expect(row.data['cover_art_path'], isNull);
          expect(row.data['has_no_cover'], 0);
        }
      } finally {
        await db.close();
      }
    });

    test(
        'a row with has_no_cover = 1 and cover_art_path = NULL is left '
        'semantically intact (WHERE excludes it)', () async {
      {
        final db = AppDatabase(openConnection(dbFile));
        try {
          await db.customSelect('SELECT 1').get();

          await _insertSong(
            db,
            filePath: '/music/nc.mp3',
            coverArtPath: null,
            hasNoCover: true,
          );
          await _insertSong(
            db,
            filePath: '/music/wc.mp3',
            coverArtPath: '/covers/stale.jpg',
            hasNoCover: false,
          );

          await db.customStatement('PRAGMA user_version = 16;');
        } finally {
          await db.close();
        }
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 19);

        final noCover = await db
            .customSelect(
              "SELECT cover_art_path, has_no_cover FROM songs "
              "WHERE file_path = '/music/nc.mp3'",
            )
            .getSingle();
        expect(noCover.data['cover_art_path'], isNull);
        expect(noCover.data['has_no_cover'], 1);

        final withCover = await db
            .customSelect(
              "SELECT cover_art_path, has_no_cover FROM songs "
              "WHERE file_path = '/music/wc.mp3'",
            )
            .getSingle();
        expect(withCover.data['cover_art_path'], isNull);
        expect(withCover.data['has_no_cover'], 0);
      } finally {
        await db.close();
      }
    });

    test('running the migration twice is idempotent', () async {
      {
        final db = AppDatabase(openConnection(dbFile));
        try {
          await db.customSelect('SELECT 1').get();
          await _insertSong(
            db,
            filePath: '/music/x.mp3',
            coverArtPath: '/covers/x.jpg',
            hasNoCover: false,
          );
          await db.customStatement('PRAGMA user_version = 16;');
        } finally {
          await db.close();
        }
      }

      {
        final db = AppDatabase(openConnection(dbFile));
        try {
          await db.customSelect('SELECT 1').get();
          expect(await _readSchemaVersion(db), 19);
        } finally {
          await db.close();
        }
      }

      {
        final db = AppDatabase(openConnection(dbFile));
        try {
          await db.customSelect('SELECT 1').get();
          await db.customStatement('PRAGMA user_version = 16;');
        } finally {
          await db.close();
        }
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 19);

        final row = await db
            .customSelect(
              "SELECT cover_art_path, has_no_cover FROM songs "
              "WHERE file_path = '/music/x.mp3'",
            )
            .getSingle();
        expect(row.data['cover_art_path'], isNull);
        expect(row.data['has_no_cover'], 0);
      } finally {
        await db.close();
      }
    });
  });
}

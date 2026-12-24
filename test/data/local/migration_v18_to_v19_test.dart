import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/domain/entities/app_preferences.dart';

const _v18AppPreferencesDdl = '''
CREATE TABLE app_preferences_table (
  id INTEGER NOT NULL PRIMARY KEY DEFAULT 0,
  is_onboarding_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_onboarding_completed IN (0, 1)),
  performance_profile TEXT NOT NULL,
  theme_mode TEXT NOT NULL,
  lyrics_alignment TEXT NOT NULL DEFAULT 'center',
  lyrics_font_size TEXT NOT NULL DEFAULT 'medium',
  lyrics_blur_enabled INTEGER NOT NULL DEFAULT 1 CHECK (lyrics_blur_enabled IN (0, 1)),
  lyrics_highlight_words INTEGER NOT NULL DEFAULT 1 CHECK (lyrics_highlight_words IN (0, 1)),
  use_system_font INTEGER NOT NULL DEFAULT 0 CHECK (use_system_font IN (0, 1))
);
''';

Future<int> _readSchemaVersion(AppDatabase db) async {
  final row = await db.customSelect('PRAGMA user_version').getSingle();
  return row.data['user_version'] as int;
}

Future<Set<String>> _readPrefsColumns(AppDatabase db) async {
  final rows =
      await db.customSelect('PRAGMA table_info(app_preferences_table)').get();
  return rows.map((r) => r.data['name'] as String).toSet();
}

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nexo_migration_v19_test_');
    dbFile = File(p.join(tempDir.path, 'nexo.sqlite'));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('Schema 19 — play_log_threshold in app_preferences_table', () {
    test('fresh install (onCreate) creates current schema with legacy default',
        () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 20);

        final cols = await _readPrefsColumns(db);
        expect(cols, contains('play_log_threshold'));

        final row = await db.select(db.appPreferencesTable).getSingle();
        expect(row.playLogThreshold, PlayLogThreshold.quarter);
      } finally {
        await db.close();
      }
    });

    test(
        'v18 -> current migration adds play_log_threshold defaulting to quarter '
        'and preserves existing preferences', () async {
      final raw = sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute(_v18AppPreferencesDdl);
        raw.execute('''
          INSERT INTO app_preferences_table (
            id, is_onboarding_completed, performance_profile, theme_mode,
            lyrics_alignment, lyrics_font_size, lyrics_blur_enabled,
            lyrics_highlight_words, use_system_font
          ) VALUES (
            0, 1, 'eco', 'dark', 'left', 'large', 0, 0, 1
          );
        ''');
        raw.execute('PRAGMA user_version = 18;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 20);

        final cols = await _readPrefsColumns(db);
        expect(cols, contains('play_log_threshold'));

        final row = await db.select(db.appPreferencesTable).getSingle();
        expect(row.isOnboardingCompleted, isTrue);
        expect(row.performanceProfile, PerformanceProfile.eco);
        expect(row.themeMode, AppThemeMode.dark);
        expect(row.lyricsAlignment, LyricsAlignment.left);
        expect(row.lyricsFontSize, LyricsFontSize.large);
        expect(row.lyricsBlurEnabled, isFalse);
        expect(row.lyricsHighlightWords, isFalse);
        expect(row.useSystemFont, isTrue);
        expect(row.playLogThreshold, PlayLogThreshold.quarter);

        for (final threshold in PlayLogThreshold.values) {
          await (db.update(db.appPreferencesTable)
                ..where((t) => t.id.equals(0)))
              .write(AppPreferencesTableCompanion(
            playLogThreshold: Value(threshold),
          ));
          final updated = await db.select(db.appPreferencesTable).getSingle();
          expect(updated.playLogThreshold, threshold);
        }
      } finally {
        await db.close();
      }
    });
  });
}

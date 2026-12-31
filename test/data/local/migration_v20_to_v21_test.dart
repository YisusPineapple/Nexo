import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/domain/entities/app_preferences.dart';

const _v20AppPreferencesDdl = '''
CREATE TABLE app_preferences_table (
  id INTEGER NOT NULL PRIMARY KEY DEFAULT 0,
  is_onboarding_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_onboarding_completed IN (0, 1)),
  performance_profile TEXT NOT NULL,
  theme_mode TEXT NOT NULL,
  lyrics_alignment TEXT NOT NULL DEFAULT 'center',
  lyrics_font_size TEXT NOT NULL DEFAULT 'medium',
  lyrics_blur_enabled INTEGER NOT NULL DEFAULT 1 CHECK (lyrics_blur_enabled IN (0, 1)),
  lyrics_highlight_words INTEGER NOT NULL DEFAULT 1 CHECK (lyrics_highlight_words IN (0, 1)),
  use_system_font INTEGER NOT NULL DEFAULT 0 CHECK (use_system_font IN (0, 1)),
  play_log_threshold TEXT NOT NULL DEFAULT 'quarter',
  play_log_threshold_percent INTEGER NOT NULL DEFAULT 25,
  play_log_max_cap_minutes INTEGER NOT NULL DEFAULT 4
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
    tempDir = await Directory.systemTemp.createTemp('nexo_migration_v21_test_');
    dbFile = File(p.join(tempDir.path, 'nexo.sqlite'));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('Schema 21 — configurable play_log_max_cap_seconds (0..300s)', () {
    test('fresh install (onCreate) defaults play_log_max_cap_seconds to 60',
        () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 26);

        final row = await db.select(db.appPreferencesTable).getSingle();
        expect(row.playLogMaxCapSeconds, 60);
      } finally {
        await db.close();
      }
    });

    test('v20 -> v21 preserves 0 (no cap) and existing preferences', () async {
      final raw = sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute(_v20AppPreferencesDdl);
        raw.execute('''
          INSERT INTO app_preferences_table (
            id, is_onboarding_completed, performance_profile, theme_mode,
            play_log_threshold_percent, play_log_max_cap_minutes
          ) VALUES (
            0, 1, 'eco', 'dark', 50, 0
          );
        ''');
        raw.execute('PRAGMA user_version = 20;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 26);

        final row = await db.select(db.appPreferencesTable).getSingle();
        expect(row.isOnboardingCompleted, isTrue);
        expect(row.performanceProfile, PerformanceProfile.eco);
        expect(row.themeMode, AppThemeMode.dark);
        expect(row.playLogThresholdPercent, 50);
        expect(row.playLogMaxCapSeconds, 0);
      } finally {
        await db.close();
      }
    });

    test(
        'v20 -> v21 converts 4 minutes to 240 seconds and clamps >5 min to 300',
        () async {
      final raw = sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute(_v20AppPreferencesDdl);
        raw.execute('''
          INSERT INTO app_preferences_table (
            id, is_onboarding_completed, performance_profile, theme_mode,
            play_log_threshold_percent, play_log_max_cap_minutes
          ) VALUES (
            0, 1, 'balanced', 'system', 25, 4
          );
        ''');
        raw.execute('PRAGMA user_version = 20;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 26);
        final row = await db.select(db.appPreferencesTable).getSingle();
        expect(row.playLogMaxCapSeconds, 240);
      } finally {
        await db.close();
      }

      await dbFile.delete();
      final rawClamped = sqlite.sqlite3.open(dbFile.path);
      try {
        rawClamped.execute(_v20AppPreferencesDdl);
        rawClamped.execute('''
          INSERT INTO app_preferences_table (
            id, is_onboarding_completed, performance_profile, theme_mode,
            play_log_threshold_percent, play_log_max_cap_minutes
          ) VALUES (
            0, 1, 'vivo', 'light', 75, 10
          );
        ''');
        rawClamped.execute('PRAGMA user_version = 20;');
      } finally {
        rawClamped.close();
      }

      final dbClamped = AppDatabase(openConnection(dbFile));
      try {
        await dbClamped.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(dbClamped), 26);
        final row =
            await dbClamped.select(dbClamped.appPreferencesTable).getSingle();
        expect(row.playLogMaxCapSeconds, 300);
      } finally {
        await dbClamped.close();
      }
    });
  });
}

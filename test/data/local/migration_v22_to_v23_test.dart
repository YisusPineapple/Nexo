import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/local/mappers/app_preferences_mapper.dart';
import 'package:nexo/domain/entities/app_preferences.dart';

const _v22PreferencesDdl = '''
CREATE TABLE app_preferences_table (
  id INTEGER NOT NULL DEFAULT 0 PRIMARY KEY,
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
  play_log_max_cap_minutes INTEGER NOT NULL DEFAULT 4,
  play_log_max_cap_seconds INTEGER NOT NULL DEFAULT 60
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
    tempDir = await Directory.systemTemp.createTemp('nexo_migration_v23_test_');
    dbFile = File(p.join(tempDir.path, 'nexo.sqlite'));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('Schema 23 — notification controls & task-removal preferences', () {
    test('fresh install (onCreate) sets schema 23 and default notification row',
        () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 23);

        final row = await db.select(db.appPreferencesTable).getSingle();
        final prefs = const AppPreferencesMapper().toEntity(row).valueOrNull!;

        expect(prefs.notificationShowLike, isTrue);
        expect(prefs.notificationShowDislike, isFalse);
        expect(prefs.notificationShowShuffle, isFalse);
        expect(prefs.notificationShowRepeat, isTrue);
        expect(prefs.notificationShowClose, isFalse);
        expect(prefs.stopOnTaskRemoved, isFalse);
      } finally {
        await db.close();
      }
    });

    test(
        'v22 -> v23 preserves existing preferences and backfills notification '
        'defaults (Like=true, Repeat=true, others=false)', () async {
      final raw = sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute(_v22PreferencesDdl);
        raw.execute('''
          INSERT INTO app_preferences_table (
            id, is_onboarding_completed, performance_profile, theme_mode,
            lyrics_alignment, lyrics_font_size, lyrics_blur_enabled,
            lyrics_highlight_words, use_system_font, play_log_threshold,
            play_log_threshold_percent, play_log_max_cap_minutes,
            play_log_max_cap_seconds
          ) VALUES (
            0, 1, 'eco', 'dark',
            'left', 'large', 0,
            0, 1, 'half',
            50, 2,
            120
          );
        ''');
        raw.execute('PRAGMA user_version = 22;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 23);

        final row = await db.select(db.appPreferencesTable).getSingle();
        final prefs = const AppPreferencesMapper().toEntity(row).valueOrNull!;

        expect(prefs.isOnboardingCompleted, isTrue);
        expect(prefs.performanceProfile, PerformanceProfile.eco);
        expect(prefs.themeMode, AppThemeMode.dark);
        expect(prefs.lyricsAlignment, LyricsAlignment.left);
        expect(prefs.lyricsFontSize, LyricsFontSize.large);
        expect(prefs.lyricsBlurEnabled, isFalse);
        expect(prefs.lyricsHighlightWords, isFalse);
        expect(prefs.useSystemFont, isTrue);
        expect(prefs.playLogThresholdPercent, 50);
        expect(prefs.playLogMaxCapSeconds, 120);

        expect(prefs.notificationShowLike, isTrue);
        expect(prefs.notificationShowDislike, isFalse);
        expect(prefs.notificationShowShuffle, isFalse);
        expect(prefs.notificationShowRepeat, isTrue);
        expect(prefs.notificationShowClose, isFalse);
        expect(prefs.stopOnTaskRemoved, isFalse);
      } finally {
        await db.close();
      }
    });
  });
}

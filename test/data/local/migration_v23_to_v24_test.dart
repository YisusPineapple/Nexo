import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/local/mappers/app_preferences_mapper.dart';
import 'package:nexo/domain/entities/app_preferences.dart';

const _v23PreferencesDdl = '''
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
  play_log_max_cap_seconds INTEGER NOT NULL DEFAULT 60,
  notification_show_like INTEGER NOT NULL DEFAULT 1 CHECK (notification_show_like IN (0, 1)),
  notification_show_dislike INTEGER NOT NULL DEFAULT 0 CHECK (notification_show_dislike IN (0, 1)),
  notification_show_shuffle INTEGER NOT NULL DEFAULT 0 CHECK (notification_show_shuffle IN (0, 1)),
  notification_show_repeat INTEGER NOT NULL DEFAULT 1 CHECK (notification_show_repeat IN (0, 1)),
  notification_show_close INTEGER NOT NULL DEFAULT 0 CHECK (notification_show_close IN (0, 1)),
  stop_on_task_removed INTEGER NOT NULL DEFAULT 0 CHECK (stop_on_task_removed IN (0, 1))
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
    tempDir = await Directory.systemTemp.createTemp('nexo_migration_v24_test_');
    dbFile = File(p.join(tempDir.path, 'nexo.sqlite'));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('Schema 24 — notification left/right action slots', () {
    test('fresh install (onCreate) sets schema 24 with Like/Repeat defaults',
        () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 25);

        final row = await db.select(db.appPreferencesTable).getSingle();
        final prefs = const AppPreferencesMapper().toEntity(row).valueOrNull!;

        expect(prefs.notificationLeftAction, NotificationAction.like);
        expect(prefs.notificationRightAction, NotificationAction.repeat);
        expect(prefs.stopOnTaskRemoved, isFalse);
      } finally {
        await db.close();
      }
    });

    test(
        'v23 -> v24 backfills default Like/Repeat slots and preserves settings',
        () async {
      final raw = sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute(_v23PreferencesDdl);
        raw.execute('''
          INSERT INTO app_preferences_table (
            id, is_onboarding_completed, performance_profile, theme_mode,
            notification_show_like, notification_show_dislike,
            notification_show_shuffle, notification_show_repeat,
            notification_show_close, stop_on_task_removed
          ) VALUES (
            0, 1, 'eco', 'dark',
            1, 0,
            0, 1,
            0, 1
          );
        ''');
        raw.execute('PRAGMA user_version = 23;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 25);

        final row = await db.select(db.appPreferencesTable).getSingle();
        final prefs = const AppPreferencesMapper().toEntity(row).valueOrNull!;

        expect(prefs.isOnboardingCompleted, isTrue);
        expect(prefs.performanceProfile, PerformanceProfile.eco);
        expect(prefs.themeMode, AppThemeMode.dark);
        expect(prefs.notificationLeftAction, NotificationAction.like);
        expect(prefs.notificationRightAction, NotificationAction.repeat);
        expect(prefs.stopOnTaskRemoved, isTrue);
      } finally {
        await db.close();
      }
    });

    test(
        'v23 -> v24 backfills custom enabled v23 toggles (dislike + close) '
        'into left/right slots', () async {
      final raw = sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute(_v23PreferencesDdl);
        raw.execute('''
          INSERT INTO app_preferences_table (
            id, is_onboarding_completed, performance_profile, theme_mode,
            notification_show_like, notification_show_dislike,
            notification_show_shuffle, notification_show_repeat,
            notification_show_close, stop_on_task_removed
          ) VALUES (
            0, 1, 'balanced', 'system',
            0, 1,
            0, 0,
            1, 0
          );
        ''');
        raw.execute('PRAGMA user_version = 23;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), 25);

        final row = await db.select(db.appPreferencesTable).getSingle();
        final prefs = const AppPreferencesMapper().toEntity(row).valueOrNull!;

        expect(prefs.notificationLeftAction, NotificationAction.dislike);
        expect(prefs.notificationRightAction, NotificationAction.close);
      } finally {
        await db.close();
      }
    });
  });
}

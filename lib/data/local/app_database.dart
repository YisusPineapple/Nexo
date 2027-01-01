import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../../core/utils/crash_logger.dart';
import '../../domain/entities/audio_format.dart';
import '../../domain/entities/crossfade_config.dart';
import '../../domain/entities/playback_queue.dart';
import '../../domain/entities/queue_source.dart';
import '../../domain/entities/repeat_mode.dart';
import '../../domain/entities/app_preferences.dart';
import '../../domain/entities/replay_gain_config.dart';
import 'converters/audio_format_converter.dart';
import 'converters/crossfade_mode_converter.dart';
import 'converters/queue_source_converter.dart';
import 'converters/queue_transition_rule_converter.dart';
import 'converters/repeat_mode_converter.dart';
import 'converters/replay_gain_mode_converter.dart';
import 'converters/string_list_converter.dart';
import 'converters/performance_profile_converter.dart';
import 'converters/app_theme_mode_converter.dart';
import 'converters/lyrics_alignment_converter.dart';
import 'converters/lyrics_font_size_converter.dart';
import 'converters/notification_action_converter.dart';
import 'converters/play_log_threshold_converter.dart';
import 'tables/active_session_table.dart';
import 'tables/item_interactions_table.dart';
import 'tables/playback_history_table.dart';
import 'tables/playback_queues_table.dart';
import 'tables/playback_settings_table.dart';
import 'tables/playlist_songs_table.dart';
import 'tables/playlists_table.dart';
import 'tables/queue_songs_table.dart';
import 'tables/songs_table.dart';
import 'tables/app_preferences_table.dart';
import 'tables/indexed_folders_table.dart';
import 'tables/excluded_folders_table.dart';

part 'app_database.g.dart';

QueryExecutor openConnection(File file) {
  return NativeDatabase.createInBackground(
    file,
    setup: (db) {
      db.execute('PRAGMA journal_mode=WAL;');
      db.execute('PRAGMA synchronous=NORMAL;');
    },
  );
}

@DriftDatabase(
  tables: [
    Songs,
    PlaybackQueues,
    QueueSongs,
    PlaybackSettingsTable,
    ActiveSessionTable,
    Playlists,
    PlaylistSongs,
    PlaybackHistory,
    ItemInteractions,
    AppPreferencesTable,
    IndexedFolders,
    ExcludedFolders,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 27;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createSearchSchema();
          await _createSortIndexes();
          await _createPlaybackHistoryIndexes();
          await into(appPreferencesTable).insert(
            AppPreferencesTableCompanion.insert(
              id: const Value(0),
              isOnboardingCompleted: const Value(false),
              performanceProfile: PerformanceProfile.balanced,
              themeMode: AppThemeMode.system,
              lyricsAlignment: const Value(LyricsAlignment.center),
              lyricsFontSize: const Value(LyricsFontSize.medium),
              lyricsBlurEnabled: const Value(true),
              lyricsHighlightWords: const Value(true),
              useSystemFont: const Value(false),
              playLogThreshold: const Value(PlayLogThreshold.quarter),
              playLogThresholdPercent: const Value(25),
              playLogMaxCapMinutes: const Value(4),
              playLogMaxCapSeconds: const Value(60),
              notificationShowLike: const Value(true),
              notificationShowDislike: const Value(false),
              notificationShowShuffle: const Value(false),
              notificationShowRepeat: const Value(true),
              notificationShowClose: const Value(false),
              notificationLeftAction: const Value(NotificationAction.like),
              notificationRightAction: const Value(NotificationAction.repeat),
              stopOnTaskRemoved: const Value(false),
              minimizeToTrayOnClose: const Value(true),
            ),
          );
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(playlists);
            await m.createTable(playlistSongs);
          }
          if (from < 3) {
            await m.createTable(playbackHistory);
            await m.createTable(itemInteractions);
          }
          if (from < 4) {
            await m.addColumn(
                playbackSettingsTable, playbackSettingsTable.isAutoDuration);
          }
          if (from < 5) {
            await m.createTable(appPreferencesTable);
            await into(appPreferencesTable).insert(
              AppPreferencesTableCompanion.insert(
                id: const Value(0),
                isOnboardingCompleted: const Value(false),
                performanceProfile: PerformanceProfile.balanced,
                themeMode: AppThemeMode.system,
                lyricsAlignment: const Value(LyricsAlignment.center),
                lyricsFontSize: const Value(LyricsFontSize.medium),
                lyricsBlurEnabled: const Value(true),
                lyricsHighlightWords: const Value(true),
                useSystemFont: const Value(false),
              ),
            );
          }
          if (from < 6) {
            await m.createTable(indexedFolders);
            await m.createTable(excludedFolders);
          }
          if (from < 7) {
            await m.addColumn(
                appPreferencesTable, appPreferencesTable.lyricsAlignment);
          }
          if (from < 8) {
            await m.addColumn(
                appPreferencesTable, appPreferencesTable.lyricsFontSize);
            await m.addColumn(
                appPreferencesTable, appPreferencesTable.lyricsBlurEnabled);
            await m.addColumn(
                appPreferencesTable, appPreferencesTable.lyricsHighlightWords);
          }
          if (from < 9) {
            await m.addColumn(songs, songs.lyricOffsetMs);
          }
          if (from < 10) {
            await m.addColumn(playbackQueues, playbackQueues.positionMs);
          }
          if (from < 11) {
            await m.addColumn(songs, songs.hasNoCover);
          }
          if (from < 12) {
            await _createSearchSchema();
            await _backfillFtsFromExistingSongs();
          }
          if (from < 13) {
            await m.addColumn(
                appPreferencesTable, appPreferencesTable.useSystemFont);
          }
          if (from < 14) {
            await m.addColumn(songs, songs.sectionKey);
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_songs_section_key ON songs (section_key);',
            );
          }
          if (from < 15) {
            await _migrateToStableSongId(m);
          }
          if (from < 16) {
            await _createSortIndexes();
          }
          if (from < 17) {
            await _invalidateLegacyCoverCache();
          }
          if (from < 18) {
            await _addExtendedSongColumns(m);
          }
          if (from < 19) {
            await _addPlayLogThresholdColumn(m);
          }
          if (from < 20) {
            await _addPlayLogSliderColumns(m);
          }
          if (from < 21) {
            await _addPlayLogMaxCapSecondsColumn(m);
          }
          if (from < 22) {
            await _createPlaybackHistoryIndexes();
          }
          if (from < 23) {
            await _addNotificationPreferenceColumns(m);
          }
          if (from < 24) {
            await _addNotificationSlotColumns(m);
          }
          if (from < 25) {
            await _addMinimizeToTrayColumn(m);
          }
          if (from < 26) {
            await _addVolumeAndReplayGainColumns(m);
          }
          if (from < 27) {
            await _addMultiQueueRuleColumns(m);
          }
        },
      );

  /// Schema 27 migration: adds per-queue Multi-Queue overhaul columns (`name`,
  /// `is_locked`, `allow_duplicates`, `album_straight_through`,
  /// `autoplay_enabled`, `transition_rule`) to `playback_queues`.
  Future<void> _addMultiQueueRuleColumns(Migrator m) async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='playback_queues'",
    ).get();
    if (tables.isEmpty) {
      await m.createTable(playbackQueues);
      return;
    }

    final rows = await customSelect('PRAGMA table_info(playback_queues)').get();
    final existingCols = rows.map((r) => r.data['name'] as String).toSet();

    Future<void> addIfMissing(String colName, GeneratedColumn col) async {
      if (!existingCols.contains(colName)) {
        await m.addColumn(playbackQueues, col);
      }
    }

    await addIfMissing('name', playbackQueues.name);
    await addIfMissing('is_locked', playbackQueues.isLocked);
    await addIfMissing('allow_duplicates', playbackQueues.allowDuplicates);
    await addIfMissing(
      'album_straight_through',
      playbackQueues.albumStraightThrough,
    );
    await addIfMissing('autoplay_enabled', playbackQueues.autoplayEnabled);
    await addIfMissing('transition_rule', playbackQueues.transitionRule);
  }

  /// Schema 26 migration: adds ReplayGain (`replay_gain_mode`,
  /// `replay_gain_pre_amp_db`, `replay_gain_prevent_clipping`) and volume
  /// (`volume`, `fine_volume_control`, `loud_volume_warning_percent`) columns
  /// to `playback_settings_table`.
  Future<void> _addVolumeAndReplayGainColumns(Migrator m) async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='playback_settings_table'",
    ).get();
    if (tables.isEmpty) {
      await m.createTable(playbackSettingsTable);
      return;
    }

    final rows =
        await customSelect('PRAGMA table_info(playback_settings_table)').get();
    final existingCols = rows.map((r) => r.data['name'] as String).toSet();

    Future<void> addIfMissing(String colName, GeneratedColumn col) async {
      if (!existingCols.contains(colName)) {
        await m.addColumn(playbackSettingsTable, col);
      }
    }

    await addIfMissing(
      'replay_gain_mode',
      playbackSettingsTable.replayGainMode,
    );
    await addIfMissing(
      'replay_gain_pre_amp_db',
      playbackSettingsTable.replayGainPreAmpDb,
    );
    await addIfMissing(
      'replay_gain_prevent_clipping',
      playbackSettingsTable.replayGainPreventClipping,
    );
    await addIfMissing('volume', playbackSettingsTable.volume);
    await addIfMissing(
      'fine_volume_control',
      playbackSettingsTable.fineVolumeControl,
    );
    await addIfMissing(
      'loud_volume_warning_percent',
      playbackSettingsTable.loudVolumeWarningPercent,
    );
  }

  /// Schema 25 migration: adds `minimize_to_tray_on_close` (default `true`)
  /// for desktop system-tray window close behavior.
  Future<void> _addMinimizeToTrayColumn(Migrator m) async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='app_preferences_table'",
    ).get();
    if (tables.isEmpty) {
      await m.createTable(appPreferencesTable);
      return;
    }

    final rows =
        await customSelect('PRAGMA table_info(app_preferences_table)').get();
    final existingCols = rows.map((r) => r.data['name'] as String).toSet();
    if (!existingCols.contains('minimize_to_tray_on_close')) {
      await m.addColumn(
        appPreferencesTable,
        appPreferencesTable.minimizeToTrayOnClose,
      );
    }
  }

  /// Schema 24 migration: adds explicit `notification_left_action` and
  /// `notification_right_action` slot columns (default `'like'` and `'repeat'`)
  /// matching Android 13+ MediaStyle's 2-custom-slot ceiling, and backfills
  /// from legacy schema-23 boolean columns when upgrading from v23.
  Future<void> _addNotificationSlotColumns(Migrator m) async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='app_preferences_table'",
    ).get();
    if (tables.isEmpty) {
      await m.createTable(appPreferencesTable);
      return;
    }

    final rows =
        await customSelect('PRAGMA table_info(app_preferences_table)').get();
    final existingCols = rows.map((r) => r.data['name'] as String).toSet();

    var addedSlotCol = false;
    if (!existingCols.contains('notification_left_action')) {
      await m.addColumn(
        appPreferencesTable,
        appPreferencesTable.notificationLeftAction,
      );
      addedSlotCol = true;
    }
    if (!existingCols.contains('notification_right_action')) {
      await m.addColumn(
        appPreferencesTable,
        appPreferencesTable.notificationRightAction,
      );
      addedSlotCol = true;
    }

    if (addedSlotCol &&
        existingCols.contains('notification_show_like') &&
        existingCols.contains('notification_show_dislike') &&
        existingCols.contains('notification_show_shuffle') &&
        existingCols.contains('notification_show_repeat') &&
        existingCols.contains('notification_show_close')) {
      final prefRows = await customSelect(
        'SELECT id, notification_show_like, notification_show_dislike, '
        'notification_show_shuffle, notification_show_repeat, '
        'notification_show_close FROM app_preferences_table',
      ).get();
      for (final row in prefRows) {
        final enabled = <String>[
          if ((row.data['notification_show_like'] as int? ?? 0) == 1) 'like',
          if ((row.data['notification_show_repeat'] as int? ?? 0) == 1)
            'repeat',
          if ((row.data['notification_show_dislike'] as int? ?? 0) == 1)
            'dislike',
          if ((row.data['notification_show_shuffle'] as int? ?? 0) == 1)
            'shuffle',
          if ((row.data['notification_show_close'] as int? ?? 0) == 1) 'close',
        ];
        final left = enabled.isNotEmpty ? enabled[0] : 'none';
        final right = enabled.length > 1 ? enabled[1] : 'none';
        await customStatement(
          'UPDATE app_preferences_table '
          'SET notification_left_action = ?, notification_right_action = ? '
          'WHERE id = ?',
          [left, right, row.data['id']],
        );
      }
    }
  }

  /// Schema 23 migration: adds configurable Android notification button flags
  /// (`notification_show_like`, `notification_show_dislike`,
  /// `notification_show_shuffle`, `notification_show_repeat`,
  /// `notification_show_close`) and `stop_on_task_removed` to
  /// `app_preferences_table`.
  Future<void> _addNotificationPreferenceColumns(Migrator m) async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='app_preferences_table'",
    ).get();
    if (tables.isEmpty) {
      await m.createTable(appPreferencesTable);
      return;
    }

    final rows =
        await customSelect('PRAGMA table_info(app_preferences_table)').get();
    final existingCols = rows.map((r) => r.data['name'] as String).toSet();

    Future<void> addIfMissing(String colName, GeneratedColumn col) async {
      if (!existingCols.contains(colName)) {
        await m.addColumn(appPreferencesTable, col);
      }
    }

    await addIfMissing(
      'notification_show_like',
      appPreferencesTable.notificationShowLike,
    );
    await addIfMissing(
      'notification_show_dislike',
      appPreferencesTable.notificationShowDislike,
    );
    await addIfMissing(
      'notification_show_shuffle',
      appPreferencesTable.notificationShowShuffle,
    );
    await addIfMissing(
      'notification_show_repeat',
      appPreferencesTable.notificationShowRepeat,
    );
    await addIfMissing(
      'notification_show_close',
      appPreferencesTable.notificationShowClose,
    );
    await addIfMissing(
      'stop_on_task_removed',
      appPreferencesTable.stopOnTaskRemoved,
    );
  }

  /// Schema 22 migration: adds secondary indexes on `playback_history` for
  /// song-level lookups (`song_id`) and chronological queries
  /// (`timestamp_utc_ms`).
  Future<void> _createPlaybackHistoryIndexes() async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='playback_history'",
    ).get();
    if (tables.isEmpty) {
      return;
    }

    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_playback_history_song_id '
      'ON playback_history (song_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_playback_history_timestamp '
      'ON playback_history (timestamp_utc_ms);',
    );
    await customStatement('ANALYZE;');
  }

  /// Schema 21 migration: adds `play_log_max_cap_seconds` (0..300 in 15s
  /// steps, default 60 where 0 disables the cap). Converts existing schema-20
  /// `play_log_max_cap_minutes` values via `MIN(minutes * 60, 300)` while
  /// preserving `0`.
  Future<void> _addPlayLogMaxCapSecondsColumn(Migrator m) async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='app_preferences_table'",
    ).get();
    if (tables.isEmpty) {
      await m.createTable(appPreferencesTable);
      return;
    }

    final rows =
        await customSelect('PRAGMA table_info(app_preferences_table)').get();
    final existingCols = rows.map((r) => r.data['name'] as String).toSet();

    if (!existingCols.contains('play_log_max_cap_seconds')) {
      await m.addColumn(
        appPreferencesTable,
        appPreferencesTable.playLogMaxCapSeconds,
      );
      if (existingCols.contains('play_log_max_cap_minutes')) {
        await customStatement('''
          UPDATE app_preferences_table
          SET play_log_max_cap_seconds = CASE
            WHEN play_log_max_cap_minutes <= 0 THEN 0
            WHEN play_log_max_cap_minutes * 60 > 300 THEN 300
            ELSE play_log_max_cap_minutes * 60
          END;
        ''');
      }
    }
  }

  /// Schema 20 migration: adds configurable percentage and minute-cap columns
  /// for offline play history (`play_log_threshold_percent` 1..100, default 25;
  /// `play_log_max_cap_minutes` 0..15, default 4 where 0 disables the cap).
  /// Migrates legacy `play_log_threshold` values when upgrading from schema 19.
  Future<void> _addPlayLogSliderColumns(Migrator m) async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='app_preferences_table'",
    ).get();
    if (tables.isEmpty) {
      await m.createTable(appPreferencesTable);
      return;
    }

    final rows =
        await customSelect('PRAGMA table_info(app_preferences_table)').get();
    final existingCols = rows.map((r) => r.data['name'] as String).toSet();

    if (!existingCols.contains('play_log_threshold_percent')) {
      await m.addColumn(
        appPreferencesTable,
        appPreferencesTable.playLogThresholdPercent,
      );
      if (existingCols.contains('play_log_threshold')) {
        await customStatement('''
          UPDATE app_preferences_table
          SET play_log_threshold_percent = CASE play_log_threshold
            WHEN 'quarter' THEN 25
            WHEN 'half' THEN 50
            WHEN 'completion' THEN 100
            ELSE 25
          END;
        ''');
      }
    }

    if (!existingCols.contains('play_log_max_cap_minutes')) {
      await m.addColumn(
        appPreferencesTable,
        appPreferencesTable.playLogMaxCapMinutes,
      );
    }
  }

  /// Schema 19 migration: adds configurable offline play-history threshold to
  /// `app_preferences_table` defaulting to `'quarter'` (25%). Creates the
  /// table if absent (e.g. minimal migration test fixtures starting before v5).
  Future<void> _addPlayLogThresholdColumn(Migrator m) async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='app_preferences_table'",
    ).get();
    if (tables.isEmpty) {
      await m.createTable(appPreferencesTable);
      return;
    }

    final rows =
        await customSelect('PRAGMA table_info(app_preferences_table)').get();
    final existingCols = rows.map((r) => r.data['name'] as String).toSet();
    if (!existingCols.contains('play_log_threshold')) {
      await m.addColumn(
        appPreferencesTable,
        appPreferencesTable.playLogThreshold,
      );
    }
  }

  /// Schema 18 migration: adds file modification timestamp (`fileModifiedUtcMs`)
  /// for incremental scanning plus extended metadata columns. Idempotent so
  /// upgrades jumping through `from < 15` (where `m.createTable(songs)` already
  /// creates the v18 table) or repeated migration passes never collide.
  Future<void> _addExtendedSongColumns(Migrator m) async {
    final rows = await customSelect('PRAGMA table_info(songs)').get();
    final existingCols = rows.map((r) => r.data['name'] as String).toSet();

    Future<void> addIfMissing(String colName, GeneratedColumn col) async {
      if (!existingCols.contains(colName)) {
        await m.addColumn(songs, col);
      }
    }

    await addIfMissing('file_modified_utc_ms', songs.fileModifiedUtcMs);
    await addIfMissing('track_total', songs.trackTotal);
    await addIfMissing('disc_total', songs.discTotal);
    await addIfMissing('composer', songs.composer);
    await addIfMissing('publisher', songs.publisher);
    await addIfMissing('copyright', songs.copyright);
    await addIfMissing('isrc', songs.isrc);
    await addIfMissing('upc', songs.upc);
    await addIfMissing('comment', songs.comment);
    await addIfMissing('is_explicit', songs.isExplicit);
  }

  /// Schema 17 migration: invalidates every cached cover art path.
  Future<void> _invalidateLegacyCoverCache() async {
    await customStatement(
      'UPDATE songs SET cover_art_path = NULL, has_no_cover = 0 '
      'WHERE cover_art_path IS NOT NULL;',
    );
  }

  Future<void> _migrateToStableSongId(Migrator m) async {
    await customStatement('PRAGMA defer_foreign_keys = ON;');

    await customStatement('''
      CREATE TEMP TABLE song_id_map AS
      SELECT id AS old_id, ROW_NUMBER() OVER (ORDER BY rowid) AS new_id
      FROM songs;
    ''');

    await customStatement(
      'CREATE TEMP TABLE songs_backup AS SELECT * FROM songs;',
    );
    await customStatement(
      'CREATE TEMP TABLE playlist_songs_backup AS SELECT * FROM playlist_songs;',
    );
    await customStatement(
      'CREATE TEMP TABLE queue_songs_backup AS SELECT * FROM queue_songs;',
    );
    await customStatement(
      'CREATE TEMP TABLE playback_history_backup AS SELECT * FROM playback_history;',
    );

    await customStatement('DROP TABLE playlist_songs;');
    await customStatement('DROP TABLE queue_songs;');
    await customStatement('DROP TABLE playback_history;');
    await customStatement('DROP TRIGGER IF EXISTS songs_fts_after_insert;');
    await customStatement('DROP TRIGGER IF EXISTS songs_fts_after_delete;');
    await customStatement('DROP TRIGGER IF EXISTS songs_fts_after_update;');
    await customStatement('DROP TABLE IF EXISTS songs_fts;');
    await customStatement('DROP TABLE songs;');

    await m.createTable(songs);
    await m.createTable(playlistSongs);
    await m.createTable(queueSongs);
    await m.createTable(playbackHistory);

    await customStatement('''
      INSERT INTO songs (
        id, title, track_artist_id, album_artist_id, album_id,
        track_number, disc_number, duration_ms, file_path, format,
        file_size_bytes, genre_names, year, cover_art_path,
        leading_silence_ms, trailing_silence_ms, replay_gain_track_db,
        replay_gain_album_db, date_added_utc_ms, is_missing,
        lyric_offset_ms, has_no_cover, section_key
      )
      SELECT
        m.new_id, s.title, s.track_artist_id, s.album_artist_id, s.album_id,
        s.track_number, s.disc_number, s.duration_ms, s.file_path, s.format,
        s.file_size_bytes, s.genre_names, s.year, s.cover_art_path,
        s.leading_silence_ms, s.trailing_silence_ms, s.replay_gain_track_db,
        s.replay_gain_album_db, s.date_added_utc_ms, s.is_missing,
        s.lyric_offset_ms, s.has_no_cover, s.section_key
      FROM songs_backup s
      JOIN song_id_map m ON m.old_id = s.id;
    ''');

    await customStatement('''
      INSERT INTO playlist_songs (playlist_id, position, song_id)
      SELECT pb.playlist_id, pb.position, m.new_id
      FROM playlist_songs_backup pb
      JOIN song_id_map m ON m.old_id = pb.song_id;
    ''');
    await _reportOrphansIfAny('playlist_songs');

    await customStatement('''
      INSERT INTO queue_songs (queue_id, list_kind, position, song_id)
      SELECT qb.queue_id, qb.list_kind, qb.position, m.new_id
      FROM queue_songs_backup qb
      JOIN song_id_map m ON m.old_id = qb.song_id;
    ''');
    await _reportOrphansIfAny('queue_songs');

    await customStatement('''
      INSERT INTO playback_history (id, song_id, timestamp_utc_ms)
      SELECT phb.id, m.new_id, phb.timestamp_utc_ms
      FROM playback_history_backup phb
      JOIN song_id_map m ON m.old_id = phb.song_id;
    ''');
    await _reportOrphansIfAny('playback_history');

    await customStatement('''
      UPDATE item_interactions
      SET item_id = (
        SELECT m.new_id FROM song_id_map m
        WHERE m.old_id = item_interactions.item_id
      )
      WHERE item_type = 'song'
        AND EXISTS (
          SELECT 1 FROM song_id_map m
          WHERE m.old_id = item_interactions.item_id
        );
    ''');

    await _createSearchSchema();
    await _backfillFtsFromExistingSongs();
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_songs_section_key ON songs (section_key);',
    );

    await customStatement('DROP TABLE song_id_map;');
    await customStatement('DROP TABLE songs_backup;');
    await customStatement('DROP TABLE playlist_songs_backup;');
    await customStatement('DROP TABLE queue_songs_backup;');
    await customStatement('DROP TABLE playback_history_backup;');
  }

  Future<void> _reportOrphansIfAny(String table) async {
    try {
      final row = await customSelect(
        'SELECT '
        '(SELECT COUNT(*) FROM ${table}_backup) - '
        '(SELECT COUNT(*) FROM $table) AS n',
      ).getSingle();
      final n = row.data['n'] as int;
      if (n > 0) {
        CrashLogger.logEvent(
          'migration.v15',
          '$n row(s) in $table referenced a song id that no longer exists '
              'and were dropped during the schema 15 migration. These entries '
              'were already orphaned before the migration (the pre-T1 SongId '
              'was the file path).',
        );
      }
    } catch (_) {}
  }

  Future<void> _createSearchSchema() async {
    await customStatement('''
CREATE VIRTUAL TABLE IF NOT EXISTS songs_fts USING fts5(
  title,
  track_artist_id,
  album_id,
  content='songs',
  content_rowid='rowid'
);
''');

    await customStatement('''
CREATE TRIGGER IF NOT EXISTS songs_fts_after_insert AFTER INSERT ON songs BEGIN
  INSERT INTO songs_fts(rowid, title, track_artist_id, album_id)
  VALUES (new.rowid, new.title, new.track_artist_id, new.album_id);
END;
''');

    await customStatement('''
CREATE TRIGGER IF NOT EXISTS songs_fts_after_delete AFTER DELETE ON songs BEGIN
  INSERT INTO songs_fts(songs_fts, rowid, title, track_artist_id, album_id)
  VALUES ('delete', old.rowid, old.title, old.track_artist_id, old.album_id);
END;
''');

    await customStatement('''
CREATE TRIGGER IF NOT EXISTS songs_fts_after_update AFTER UPDATE ON songs BEGIN
  INSERT INTO songs_fts(songs_fts, rowid, title, track_artist_id, album_id)
  VALUES ('delete', old.rowid, old.title, old.track_artist_id, old.album_id);
  INSERT INTO songs_fts(rowid, title, track_artist_id, album_id)
  VALUES (new.rowid, new.title, new.track_artist_id, new.album_id);
END;
''');

    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_songs_album_id ON songs (album_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_songs_track_artist_id '
      'ON songs (track_artist_id);',
    );
  }

  Future<void> _backfillFtsFromExistingSongs() async {
    await customStatement('''
INSERT INTO songs_fts(rowid, title, track_artist_id, album_id)
SELECT rowid, title, track_artist_id, album_id FROM songs;
''');
  }

  Future<void> _createSortIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_songs_title_lower '
      'ON songs (LOWER(title));',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_songs_artist_lower '
      'ON songs (LOWER(track_artist_id));',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_songs_album_lower '
      'ON songs (LOWER(album_id));',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_songs_year ON songs (year);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_songs_duration ON songs (duration_ms);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_songs_date_added '
      'ON songs (date_added_utc_ms);',
    );

    await customStatement('ANALYZE;');
  }
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/playback_repository_impl.dart';
import 'package:nexo/domain/entities/crossfade_config.dart';
import 'package:nexo/domain/entities/replay_gain_config.dart';

const _v25PlaybackSettingsDdl = '''
CREATE TABLE playback_settings_table (
  id INTEGER NOT NULL DEFAULT 0 PRIMARY KEY,
  crossfade_mode TEXT NOT NULL,
  crossfade_duration_ms INTEGER NOT NULL,
  is_auto_duration INTEGER NOT NULL DEFAULT 0 CHECK (is_auto_duration IN (0, 1)),
  speed_hundredths INTEGER NOT NULL,
  pitch_correction_enabled INTEGER NOT NULL CHECK (pitch_correction_enabled IN (0, 1))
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
    tempDir = await Directory.systemTemp.createTemp('nexo_migration_v26_test_');
    dbFile = File(p.join(tempDir.path, 'nexo.sqlite'));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('Schema 26 — ReplayGain & volume options in playback_settings_table',
      () {
    test('fresh install (onCreate) sets schema >= 26 with all new columns',
        () async {
      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), greaterThanOrEqualTo(26));

        final cols = await db
            .customSelect('PRAGMA table_info(playback_settings_table)')
            .get();
        final colNames = cols.map((r) => r.data['name'] as String).toSet();
        expect(
          colNames,
          containsAll(const [
            'replay_gain_mode',
            'replay_gain_pre_amp_db',
            'replay_gain_prevent_clipping',
            'volume',
            'fine_volume_control',
            'loud_volume_warning_percent',
          ]),
        );
      } finally {
        await db.close();
      }
    });

    test(
        'v25 -> v26 preserves existing crossfade/speed settings and backfills '
        'ReplayGain & volume defaults', () async {
      final raw = sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute(_v25PlaybackSettingsDdl);
        raw.execute('''
          INSERT INTO playback_settings_table (
            id, crossfade_mode, crossfade_duration_ms, is_auto_duration,
            speed_hundredths, pitch_correction_enabled
          ) VALUES (
            0, 'fixed', 5000, 0,
            125, 1
          );
        ''');
        raw.execute('PRAGMA user_version = 25;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(openConnection(dbFile));
      try {
        await db.customSelect('SELECT 1').get();
        expect(await _readSchemaVersion(db), greaterThanOrEqualTo(26));

        final repo = PlaybackRepositoryImpl(db);
        final settings = (await repo.getPlaybackSettings()).valueOrNull!;

        expect(settings.crossfade.mode, CrossfadeMode.fixed);
        expect(settings.crossfade.duration, const Duration(seconds: 5));
        expect(settings.speed.speedHundredths, 125);
        expect(settings.speed.pitchCorrectionEnabled, isTrue);

        expect(settings.replayGain.mode, ReplayGainMode.track);
        expect(settings.replayGain.preAmpDb, 0.0);
        expect(settings.replayGain.preventClipping, isTrue);
        expect(settings.volume, 1.0);
        expect(settings.fineVolumeControl, isFalse);
        expect(settings.loudVolumeWarningPercent, 0);
      } finally {
        await db.close();
      }
    });
  });
}

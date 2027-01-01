import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/crossfade_config.dart';
import '../../domain/entities/playback_queue.dart';
import '../../domain/entities/playback_settings.dart';
import '../../domain/entities/playback_speed.dart';
import '../../domain/entities/queue_summary.dart';
import '../../domain/entities/replay_gain_config.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/playback_repository.dart';
import '../../domain/value_objects/queue_id.dart';
import '../local/app_database.dart';
import '../local/mappers/playback_queue_mapper.dart';
import '../local/mappers/song_mapper.dart';

class PlaybackRepositoryImpl implements PlaybackRepository {
  PlaybackRepositoryImpl(
    this._db, {
    PlaybackQueueMapper queueMapper = const PlaybackQueueMapper(),
    SongMapper songMapper = const SongMapper(),
  })  : _queueMapper = queueMapper,
        _songMapper = songMapper;

  final AppDatabase _db;
  final PlaybackQueueMapper _queueMapper;
  final SongMapper _songMapper;

  @override
  Future<Result<PlaybackQueue, Failure>> getQueue(QueueId id) async {
    try {
      final row = await (_db.select(_db.playbackQueues)
            ..where((t) => t.id.equals(id.value)))
          .getSingleOrNull();
      if (row == null) {
        return Err(NotFoundFailure('No queue found with id "${id.value}".'));
      }
      return await _hydrateQueue(row);
    } catch (e) {
      return Err(
          UnexpectedFailure('Failed to fetch queue "${id.value}".', cause: e));
    }
  }

  @override
  Future<Result<List<QueueSummary>, Failure>> getQueueSummaries() async {
    try {
      final rows = await _db.select(_db.playbackQueues).get();
      if (rows.isEmpty) {
        return const Ok(<QueueSummary>[]);
      }
      final countRows = await _db
          .customSelect(
            "SELECT queue_id, COUNT(*) AS song_count "
            "FROM queue_songs WHERE list_kind = 'current' GROUP BY queue_id",
          )
          .get();
      final counts = <String, int>{
        for (final r in countRows)
          r.data['queue_id'] as String: r.data['song_count'] as int,
      };
      return Ok([
        for (final row in rows)
          QueueSummary(
            id: QueueId(row.id),
            source: row.source,
            currentIndex: row.currentIndex,
            repeatMode: row.repeatMode,
            shuffleEnabled: row.shuffleEnabled,
            position: Duration(milliseconds: row.positionMs),
            songCount: counts[row.id] ?? 0,
            name: row.name,
            isLocked: row.isLocked,
            allowDuplicates: row.allowDuplicates,
            albumStraightThrough: row.albumStraightThrough,
            autoplayEnabled: row.autoplayEnabled,
            transitionRule: row.transitionRule,
          ),
      ]);
    } catch (e) {
      return Err(
        UnexpectedFailure('Failed to fetch queue summaries.', cause: e),
      );
    }
  }

  @override
  Future<Result<List<PlaybackQueue>, Failure>> getAllQueues() async {
    try {
      final rows = await _db.select(_db.playbackQueues).get();
      final queues = <PlaybackQueue>[];
      for (final row in rows) {
        final result = await _hydrateQueue(row);
        switch (result) {
          case Err(error: final e):
            return Err(e);
          case Ok(value: final queue):
            queues.add(queue);
        }
      }
      return Ok(queues);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to fetch all queues.', cause: e));
    }
  }

  Future<Result<PlaybackQueue, Failure>> _hydrateQueue(
    PlaybackQueueRow row,
  ) async {
    final queueSongRows = await (_db.select(_db.queueSongs)
          ..where((t) => t.queueId.equals(row.id)))
        .get();

    final currentRefs = queueSongRows
        .where((r) => r.listKind == 'current')
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final preShuffleRefs = queueSongRows
        .where((r) => r.listKind == 'preShuffle')
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    final referencedIds = {
      ...currentRefs.map((r) => r.songId),
      ...preShuffleRefs.map((r) => r.songId),
    }.toList();

    final songById = <int, SongRow>{};
    const chunkSize = 500;
    for (var i = 0; i < referencedIds.length; i += chunkSize) {
      final chunk = referencedIds.sublist(
        i,
        math.min(i + chunkSize, referencedIds.length),
      );
      final songRows =
          await (_db.select(_db.songs)..where((t) => t.id.isIn(chunk))).get();
      for (final songRow in songRows) {
        songById[songRow.id] = songRow;
      }
    }

    Result<List<Song>, Failure> resolve(List<QueueSongRow> refs) {
      final songs = <Song>[];
      for (final ref in refs) {
        final songRow = songById[ref.songId];
        if (songRow == null) {
          continue;
        }
        final entityResult = _songMapper.toEntity(songRow);
        switch (entityResult) {
          case Err(error: final e):
            return Err(e);
          case Ok(value: final song):
            songs.add(song);
        }
      }
      return Ok(songs);
    }

    final currentResult = resolve(currentRefs);
    final List<Song> currentSongs;
    switch (currentResult) {
      case Err(error: final e):
        return Err(e);
      case Ok(value: final songs):
        currentSongs = songs;
    }

    List<Song>? preShuffleSongs;
    if (row.shuffleEnabled) {
      final preShuffleResult = resolve(preShuffleRefs);
      switch (preShuffleResult) {
        case Err(error: final e):
          return Err(e);
        case Ok(value: final songs):
          preShuffleSongs = songs;
      }
    }

    return _queueMapper.toEntity(
      row: row,
      currentSongs: currentSongs,
      preShuffleSongs: preShuffleSongs,
    );
  }

  @override
  Future<Result<void, Failure>> saveQueue(PlaybackQueue queue) async {
    try {
      await _db.transaction(() async {
        await _db
            .into(_db.playbackQueues)
            .insertOnConflictUpdate(_queueMapper.toQueueCompanion(queue));
        await (_db.delete(_db.queueSongs)
              ..where((t) => t.queueId.equals(queue.id.value)))
            .go();
        await _db.batch((batch) {
          batch.insertAll(
            _db.queueSongs,
            _queueMapper.toQueueSongCompanions(queue),
          );
        });
      });
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to save queue "${queue.id.value}".',
          cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> updateQueuePosition(
    QueueId id,
    Duration position,
  ) async {
    try {
      final rowsUpdated = await (_db.update(_db.playbackQueues)
            ..where((t) => t.id.equals(id.value)))
          .write(PlaybackQueuesCompanion(
        positionMs: Value(position.inMilliseconds),
      ));
      if (rowsUpdated == 0) {
        return Err(NotFoundFailure('No queue found with id "${id.value}".'));
      }
      return const Ok(null);
    } catch (e) {
      return Err(
          UnexpectedFailure('Failed to update queue position.', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> deleteQueue(QueueId id) async {
    try {
      final deleted = await _db.transaction(() async {
        final deletedCount = await (_db.delete(_db.playbackQueues)
              ..where((t) => t.id.equals(id.value)))
            .go();
        if (deletedCount == 0) {
          return false;
        }
        await (_db.delete(_db.queueSongs)
              ..where((t) => t.queueId.equals(id.value)))
            .go();
        return true;
      });
      if (!deleted) {
        return Err(NotFoundFailure('No queue found with id "${id.value}".'));
      }
      return const Ok(null);
    } catch (e) {
      return Err(
          UnexpectedFailure('Failed to delete queue "${id.value}".', cause: e));
    }
  }

  @override
  Future<Result<PlaybackSettings, Failure>> getPlaybackSettings() async {
    try {
      final rows = await _db.select(_db.playbackSettingsTable).get();
      if (rows.isEmpty) {
        return const Ok(PlaybackSettings.defaults);
      }

      final row = rows.last;

      final crossfadeResult = CrossfadeConfig.create(
        mode: row.crossfadeMode,
        duration: Duration(milliseconds: row.crossfadeDurationMs),
        isAutoDuration: row.isAutoDuration,
      );
      final speedResult = PlaybackSpeed.create(
        multiplier: row.speedHundredths / 100,
        pitchCorrectionEnabled: row.pitchCorrectionEnabled,
      );

      final CrossfadeConfig crossfade;
      switch (crossfadeResult) {
        case Err(error: final e):
          return Err(e);
        case Ok(value: final v):
          crossfade = v;
      }

      final PlaybackSpeed speed;
      switch (speedResult) {
        case Err(error: final e):
          return Err(e);
        case Ok(value: final v):
          speed = v;
      }

      final replayGain = ReplayGainConfig(
        mode: row.replayGainMode,
        preAmpDb: row.replayGainPreAmpDb.clamp(
          ReplayGainConfig.minPreAmpDb,
          ReplayGainConfig.maxPreAmpDb,
        ),
        preventClipping: row.replayGainPreventClipping,
      );

      return Ok(PlaybackSettings(
        crossfade: crossfade,
        speed: speed,
        replayGain: replayGain,
        volume: row.volume.clamp(
          PlaybackSettings.minVolume,
          PlaybackSettings.maxVolume,
        ),
        fineVolumeControl: row.fineVolumeControl,
        loudVolumeWarningPercent: row.loudVolumeWarningPercent,
      ));
    } catch (e) {
      return Err(
          UnexpectedFailure('Failed to fetch playback settings.', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> savePlaybackSettings(
    PlaybackSettings settings,
  ) async {
    try {
      await _db.transaction(() async {
        await _db.delete(_db.playbackSettingsTable).go();

        await _db.into(_db.playbackSettingsTable).insert(
              PlaybackSettingsTableCompanion.insert(
                id: const Value(0),
                crossfadeMode: settings.crossfade.mode,
                crossfadeDurationMs: settings.crossfade.duration.inMilliseconds,
                isAutoDuration: Value(settings.crossfade.isAutoDuration),
                speedHundredths: settings.speed.speedHundredths,
                pitchCorrectionEnabled: settings.speed.pitchCorrectionEnabled,
                replayGainMode: Value(settings.replayGain.mode),
                replayGainPreAmpDb: Value(settings.replayGain.preAmpDb),
                replayGainPreventClipping:
                    Value(settings.replayGain.preventClipping),
                volume: Value(settings.volume),
                fineVolumeControl: Value(settings.fineVolumeControl),
                loudVolumeWarningPercent:
                    Value(settings.loudVolumeWarningPercent),
              ),
            );
      });
      return const Ok(null);
    } catch (e) {
      return Err(
          UnexpectedFailure('Failed to save playback settings.', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> saveActiveSession(
    ActiveSessionSnapshot snapshot,
  ) async {
    try {
      await _db.transaction(() async {
        await _db.delete(_db.activeSessionTable).go();

        await _db.into(_db.activeSessionTable).insert(
              ActiveSessionTableCompanion.insert(
                id: const Value(0),
                activeQueueId: snapshot.activeQueueId.value,
                positionMs: snapshot.position.inMilliseconds,
              ),
            );
      });
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to save active session.', cause: e));
    }
  }

  @override
  Future<Result<ActiveSessionSnapshot?, Failure>> getLastSession() async {
    try {
      final rows = await _db.select(_db.activeSessionTable).get();
      if (rows.isEmpty) {
        return const Ok(null);
      }

      final row = rows.last;
      return Ok((
        activeQueueId: QueueId(row.activeQueueId),
        position: Duration(milliseconds: row.positionMs),
      ));
    } catch (e) {
      return Err(
          UnexpectedFailure('Failed to fetch active session.', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> clearActiveSession() async {
    try {
      await _db.delete(_db.activeSessionTable).go();
      return const Ok(null);
    } catch (e) {
      return Err(
          UnexpectedFailure('Failed to clear active session.', cause: e));
    }
  }
}

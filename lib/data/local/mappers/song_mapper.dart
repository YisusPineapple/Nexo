import 'package:drift/drift.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/result.dart';
import '../../../domain/entities/silence_trim_points.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/value_objects/album_id.dart';
import '../../../domain/value_objects/artist_id.dart';
import '../../../domain/value_objects/song_id.dart';
import '../app_database.dart';

class SongMapper {
  const SongMapper();

  Result<Song, Failure> toEntity(SongRow row) {
    return Song.create(
      id: SongId(row.id),
      title: row.title,
      trackArtistId: ArtistId(row.trackArtistId),
      albumArtistId:
          row.albumArtistId == null ? null : ArtistId(row.albumArtistId!),
      albumId: row.albumId == null ? null : AlbumId(row.albumId!),
      trackNumber: row.trackNumber,
      trackTotal: row.trackTotal,
      discNumber: row.discNumber,
      discTotal: row.discTotal,
      duration: Duration(milliseconds: row.durationMs),
      filePath: row.filePath,
      format: row.format,
      fileSizeBytes: row.fileSizeBytes,
      fileModifiedUtc: row.fileModifiedUtcMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(
              row.fileModifiedUtcMs,
              isUtc: true,
            )
          : null,
      genreNames: row.genreNames,
      year: row.year,
      coverArtPath: row.coverArtPath,
      silenceTrim: SilenceTrimPoints(
        leadingSilenceMs: row.leadingSilenceMs,
        trailingSilenceMs: row.trailingSilenceMs,
      ),
      replayGainTrackDb: row.replayGainTrackDb,
      replayGainAlbumDb: row.replayGainAlbumDb,
      dateAddedUtc: DateTime.fromMillisecondsSinceEpoch(
        row.dateAddedUtcMs,
        isUtc: true,
      ),
      isMissing: row.isMissing,
      lyricOffsetMs: row.lyricOffsetMs,
      hasNoCover: row.hasNoCover,
      sectionKey: row.sectionKey,
      composer: row.composer,
      publisher: row.publisher,
      copyright: row.copyright,
      isrc: row.isrc,
      upc: row.upc,
      comment: row.comment,
      isExplicit: row.isExplicit,
    );
  }

  /// Full companion, including `id`. Used by callers that genuinely own
  /// the id (tests seeding specific rows, restore-from-backup flows).
  SongsCompanion toCompanion(Song song) {
    return SongsCompanion.insert(
      id: Value(song.id.value),
      title: song.title,
      trackArtistId: song.trackArtistId.value,
      albumArtistId: Value(song.albumArtistId?.value),
      albumId: Value(song.albumId?.value),
      trackNumber: Value(song.trackNumber),
      trackTotal: Value(song.trackTotal),
      discNumber: Value(song.discNumber),
      discTotal: Value(song.discTotal),
      durationMs: song.duration.inMilliseconds,
      filePath: song.filePath,
      format: song.format,
      fileSizeBytes: song.fileSizeBytes,
      fileModifiedUtcMs: Value(
        song.fileModifiedUtc?.toUtc().millisecondsSinceEpoch ?? 0,
      ),
      genreNames: song.genreNames,
      year: Value(song.year),
      coverArtPath: Value(song.coverArtPath),
      leadingSilenceMs: Value(song.silenceTrim.leadingSilenceMs),
      trailingSilenceMs: Value(song.silenceTrim.trailingSilenceMs),
      replayGainTrackDb: Value(song.replayGainTrackDb),
      replayGainAlbumDb: Value(song.replayGainAlbumDb),
      dateAddedUtcMs: song.dateAddedUtc.toUtc().millisecondsSinceEpoch,
      isMissing: Value(song.isMissing),
      lyricOffsetMs: Value(song.lyricOffsetMs),
      hasNoCover: Value(song.hasNoCover),
      sectionKey: Value(song.sectionKey),
      composer: Value(song.composer),
      publisher: Value(song.publisher),
      copyright: Value(song.copyright),
      isrc: Value(song.isrc),
      upc: Value(song.upc),
      comment: Value(song.comment),
      isExplicit: Value(song.isExplicit),
    );
  }

  /// Companion variant that OMITS `id`, for the scanner's initial insert path.
  SongsCompanion toCompanionForUpsert(Song song) {
    return SongsCompanion(
      title: Value(song.title),
      trackArtistId: Value(song.trackArtistId.value),
      albumArtistId: Value(song.albumArtistId?.value),
      albumId: Value(song.albumId?.value),
      trackNumber: Value(song.trackNumber),
      trackTotal: Value(song.trackTotal),
      discNumber: Value(song.discNumber),
      discTotal: Value(song.discTotal),
      durationMs: Value(song.duration.inMilliseconds),
      filePath: Value(song.filePath),
      format: Value(song.format),
      fileSizeBytes: Value(song.fileSizeBytes),
      fileModifiedUtcMs: Value(
        song.fileModifiedUtc?.toUtc().millisecondsSinceEpoch ?? 0,
      ),
      genreNames: Value(song.genreNames),
      year: Value(song.year),
      coverArtPath: Value(song.coverArtPath),
      leadingSilenceMs: Value(song.silenceTrim.leadingSilenceMs),
      trailingSilenceMs: Value(song.silenceTrim.trailingSilenceMs),
      replayGainTrackDb: Value(song.replayGainTrackDb),
      replayGainAlbumDb: Value(song.replayGainAlbumDb),
      dateAddedUtcMs: Value(song.dateAddedUtc.toUtc().millisecondsSinceEpoch),
      isMissing: Value(song.isMissing),
      lyricOffsetMs: Value(song.lyricOffsetMs),
      hasNoCover: Value(song.hasNoCover),
      sectionKey: Value(song.sectionKey),
      composer: Value(song.composer),
      publisher: Value(song.publisher),
      copyright: Value(song.copyright),
      isrc: Value(song.isrc),
      upc: Value(song.upc),
      comment: Value(song.comment),
      isExplicit: Value(song.isExplicit),
    );
  }

  /// Companion used in the `DO UPDATE` branch of
  /// `DoUpdate(..., target: [songs.filePath])`.
  ///
  /// Updates only scanner-owned metadata columns so existing user and
  /// post-scan state is preserved across rescans: `lyricOffsetMs`,
  /// `dateAddedUtcMs`, `leadingSilenceMs`, and `trailingSilenceMs`.
  SongsCompanion toScannerUpdateCompanion(
    Song song, {
    bool updateCover = false,
  }) {
    return SongsCompanion(
      title: Value(song.title),
      trackArtistId: Value(song.trackArtistId.value),
      albumArtistId: Value(song.albumArtistId?.value),
      albumId: Value(song.albumId?.value),
      trackNumber: Value(song.trackNumber),
      trackTotal: Value(song.trackTotal),
      discNumber: Value(song.discNumber),
      discTotal: Value(song.discTotal),
      durationMs: Value(song.duration.inMilliseconds),
      format: Value(song.format),
      fileSizeBytes: Value(song.fileSizeBytes),
      fileModifiedUtcMs: Value(
        song.fileModifiedUtc?.toUtc().millisecondsSinceEpoch ?? 0,
      ),
      genreNames: Value(song.genreNames),
      year: Value(song.year),
      coverArtPath:
          updateCover ? Value(song.coverArtPath) : const Value.absent(),
      replayGainTrackDb: Value(song.replayGainTrackDb),
      replayGainAlbumDb: Value(song.replayGainAlbumDb),
      isMissing: Value(song.isMissing),
      hasNoCover: updateCover ? Value(song.hasNoCover) : const Value.absent(),
      sectionKey: Value(song.sectionKey),
      composer: Value(song.composer),
      publisher: Value(song.publisher),
      copyright: Value(song.copyright),
      isrc: Value(song.isrc),
      upc: Value(song.upc),
      comment: Value(song.comment),
      isExplicit: Value(song.isExplicit),
    );
  }
}

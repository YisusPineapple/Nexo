import 'package:flutter_test/flutter_test.dart';

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/local/mappers/song_mapper.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/silence_trim_points.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/album_id.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';

Song _fullSong({
  String? coverArtPath = '/cache/covers/s1.jpg',
  bool hasNoCover = true,
}) {
  return Song.create(
    id: const SongId(1),
    title: 'Test Song',
    trackArtistId: const ArtistId('artist-1'),
    albumArtistId: const ArtistId('album-artist-1'),
    albumId: const AlbumId('album-1'),
    trackNumber: 3,
    trackTotal: 12,
    discNumber: 1,
    discTotal: 2,
    duration: const Duration(minutes: 4, seconds: 12),
    filePath: '/music/test.flac',
    format: AudioFormat.flac,
    fileSizeBytes: 25000000,
    fileModifiedUtc: DateTime.utc(2026, 2, 1, 12, 0),
    genreNames: const ['Ambient', 'Electronic'],
    year: 2020,
    coverArtPath: coverArtPath,
    silenceTrim: const SilenceTrimPoints(
      leadingSilenceMs: 120,
      trailingSilenceMs: 340,
    ),
    replayGainTrackDb: -6.5,
    replayGainAlbumDb: -7.1,
    dateAddedUtc: DateTime.utc(2026, 1, 15, 10, 30),
    isMissing: true,
    lyricOffsetMs: 500,
    hasNoCover: hasNoCover,
    sectionKey: 'T',
    composer: 'Composer Name',
    publisher: 'Warp Records',
    copyright: '2020 Label',
    isrc: 'USRC17607839',
    upc: '123456789012',
    comment: 'Remastered',
    isExplicit: true,
  ).valueOrNull!;
}

SongRow _rowFrom(SongsCompanion companion) {
  return SongRow(
    id: companion.id.value,
    title: companion.title.value,
    trackArtistId: companion.trackArtistId.value,
    albumArtistId: companion.albumArtistId.value,
    albumId: companion.albumId.value,
    trackNumber: companion.trackNumber.value,
    trackTotal: companion.trackTotal.value,
    discNumber: companion.discNumber.value,
    discTotal: companion.discTotal.value,
    durationMs: companion.durationMs.value,
    filePath: companion.filePath.value,
    format: companion.format.value,
    fileSizeBytes: companion.fileSizeBytes.value,
    fileModifiedUtcMs: companion.fileModifiedUtcMs.value,
    genreNames: companion.genreNames.value,
    year: companion.year.value,
    coverArtPath: companion.coverArtPath.value,
    leadingSilenceMs: companion.leadingSilenceMs.value,
    trailingSilenceMs: companion.trailingSilenceMs.value,
    replayGainTrackDb: companion.replayGainTrackDb.value,
    replayGainAlbumDb: companion.replayGainAlbumDb.value,
    dateAddedUtcMs: companion.dateAddedUtcMs.value,
    isMissing: companion.isMissing.value,
    lyricOffsetMs: companion.lyricOffsetMs.value,
    hasNoCover: companion.hasNoCover.value,
    sectionKey: companion.sectionKey.value,
    composer: companion.composer.value,
    publisher: companion.publisher.value,
    copyright: companion.copyright.value,
    isrc: companion.isrc.value,
    upc: companion.upc.value,
    comment: companion.comment.value,
    isExplicit: companion.isExplicit.value,
  );
}

void main() {
  const mapper = SongMapper();

  test('toCompanion -> toEntity round-trips every field exactly', () {
    final original = _fullSong();
    final roundTripped =
        mapper.toEntity(_rowFrom(mapper.toCompanion(original))).valueOrNull!;

    expect(roundTripped.id, original.id);
    expect(roundTripped.title, original.title);
    expect(roundTripped.trackArtistId, original.trackArtistId);
    expect(roundTripped.albumArtistId, original.albumArtistId);
    expect(roundTripped.albumId, original.albumId);
    expect(roundTripped.trackNumber, original.trackNumber);
    expect(roundTripped.trackTotal, original.trackTotal);
    expect(roundTripped.discNumber, original.discNumber);
    expect(roundTripped.discTotal, original.discTotal);
    expect(roundTripped.duration, original.duration);
    expect(roundTripped.format, original.format);
    expect(roundTripped.fileModifiedUtc, original.fileModifiedUtc);
    expect(roundTripped.genreNames, original.genreNames);
    expect(roundTripped.year, original.year);
    expect(roundTripped.coverArtPath, original.coverArtPath);
    expect(roundTripped.silenceTrim, original.silenceTrim);
    expect(roundTripped.replayGainTrackDb, original.replayGainTrackDb);
    expect(roundTripped.dateAddedUtc, original.dateAddedUtc);
    expect(roundTripped.isMissing, original.isMissing);
    expect(roundTripped.lyricOffsetMs, original.lyricOffsetMs);
    expect(roundTripped.hasNoCover, original.hasNoCover);
    expect(roundTripped.sectionKey, original.sectionKey);
    expect(roundTripped.composer, original.composer);
    expect(roundTripped.publisher, original.publisher);
    expect(roundTripped.copyright, original.copyright);
    expect(roundTripped.isrc, original.isrc);
    expect(roundTripped.upc, original.upc);
    expect(roundTripped.comment, original.comment);
    expect(roundTripped.isExplicit, original.isExplicit);
  });

  test('handles a song with no optional fields set', () {
    final minimal = Song.create(
      id: const SongId(2),
      title: 'Minimal',
      trackArtistId: const ArtistId('artist-2'),
      duration: const Duration(minutes: 2),
      filePath: '/music/minimal.mp3',
      format: AudioFormat.mp3,
      fileSizeBytes: 1000,
      dateAddedUtc: DateTime.utc(2026, 1, 1),
    ).valueOrNull!;

    final companion = mapper.toCompanion(minimal);
    expect(companion.albumArtistId.value, isNull);
    expect(companion.albumId.value, isNull);

    final roundTripped = mapper.toEntity(_rowFrom(companion)).valueOrNull!;
    expect(roundTripped.albumArtistId, isNull);
    expect(roundTripped.trackTotal, isNull);
    expect(roundTripped.discTotal, isNull);
    expect(roundTripped.fileModifiedUtc, isNull);
    expect(roundTripped.genreNames, isEmpty);
    expect(roundTripped.lyricOffsetMs, 0);
    expect(roundTripped.hasNoCover, isFalse);
    expect(roundTripped.sectionKey, '#');
    expect(roundTripped.composer, isNull);
    expect(roundTripped.publisher, isNull);
    expect(roundTripped.copyright, isNull);
    expect(roundTripped.isrc, isNull);
    expect(roundTripped.upc, isNull);
    expect(roundTripped.comment, isNull);
    expect(roundTripped.isExplicit, isNull);
  });

  test(
      'toScannerUpdateCompanion omits user, post-scan, and cover columns '
      'by default while including extended metadata and fileModifiedUtcMs', () {
    final song = _fullSong();
    final companion = mapper.toScannerUpdateCompanion(song);

    expect(companion.title.present, isTrue);
    expect(companion.fileSizeBytes.present, isTrue);
    expect(companion.fileModifiedUtcMs.present, isTrue);
    expect(companion.composer.present, isTrue);
    expect(companion.isrc.present, isTrue);
    expect(companion.sectionKey.present, isTrue);

    expect(companion.id.present, isFalse);
    expect(companion.filePath.present, isFalse);
    expect(companion.coverArtPath.present, isFalse);
    expect(companion.leadingSilenceMs.present, isFalse);
    expect(companion.trailingSilenceMs.present, isFalse);
    expect(companion.dateAddedUtcMs.present, isFalse);
    expect(companion.lyricOffsetMs.present, isFalse);
    expect(companion.hasNoCover.present, isFalse);
  });

  test(
      'toScannerUpdateCompanion updates coverArtPath and hasNoCover only '
      'when updateCover is true', () {
    final song = _fullSong(
      coverArtPath: '/cache/covers/new.jpg',
      hasNoCover: false,
    );
    final companion = mapper.toScannerUpdateCompanion(
      song,
      updateCover: true,
    );

    expect(companion.coverArtPath.present, isTrue);
    expect(companion.coverArtPath.value, '/cache/covers/new.jpg');
    expect(companion.hasNoCover.present, isTrue);
    expect(companion.hasNoCover.value, isFalse);
    expect(companion.lyricOffsetMs.present, isFalse);
    expect(companion.dateAddedUtcMs.present, isFalse);
    expect(companion.leadingSilenceMs.present, isFalse);
    expect(companion.trailingSilenceMs.present, isFalse);
  });

  test(
      'toScannerUpdateCompanion writes null coverArtPath and false '
      'hasNoCover when updateCover is true for a retryable failure', () {
    final song = _fullSong(
      coverArtPath: null,
      hasNoCover: false,
    );
    final companion = mapper.toScannerUpdateCompanion(
      song,
      updateCover: true,
    );

    expect(companion.coverArtPath.present, isTrue);
    expect(companion.coverArtPath.value, isNull);
    expect(companion.hasNoCover.present, isTrue);
    expect(companion.hasNoCover.value, isFalse);
  });
}

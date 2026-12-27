import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:audio_metadata_reader/audio_metadata_reader.dart' as amr;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import '../../domain/entities/audio_format.dart';

/// Metadata extracted from a single audio file, normalized into the shape
/// `_buildSong` in `song_repository_impl.dart` and `LyricsRepositoryImpl`
/// consume.
class ExtractedMetadata {
  const ExtractedMetadata({
    required this.title,
    required this.artist,
    required this.albumArtist,
    required this.album,
    required this.trackNumber,
    required this.trackTotal,
    required this.discNumber,
    required this.discTotal,
    required this.duration,
    required this.genres,
    required this.year,
    required this.coverArtBytes,
    required this.replayGainTrackDb,
    required this.replayGainAlbumDb,
    required this.composer,
    required this.publisher,
    required this.copyright,
    required this.isrc,
    required this.upc,
    required this.comment,
    required this.isExplicit,
    required this.lyrics,
  });

  final String? title;
  final String? artist;
  final String? albumArtist;
  final String? album;
  final int? trackNumber;
  final int? trackTotal;
  final int? discNumber;
  final int? discTotal;
  final Duration duration;
  final List<String> genres;
  final int? year;
  final Uint8List? coverArtBytes;
  final double? replayGainTrackDb;
  final double? replayGainAlbumDb;
  final String? composer;
  final String? publisher;
  final String? copyright;
  final String? isrc;
  final String? upc;
  final String? comment;
  final bool? isExplicit;
  final String? lyrics;

  factory ExtractedMetadata.empty() {
    return const ExtractedMetadata(
      title: null,
      artist: null,
      albumArtist: null,
      album: null,
      trackNumber: null,
      trackTotal: null,
      discNumber: null,
      discTotal: null,
      duration: Duration.zero,
      genres: [],
      year: null,
      coverArtBytes: null,
      replayGainTrackDb: null,
      replayGainAlbumDb: null,
      composer: null,
      publisher: null,
      copyright: null,
      isrc: null,
      upc: null,
      comment: null,
      isExplicit: null,
      lyrics: null,
    );
  }
}

/// Reports elapsed microseconds for an individual metadata operation.
typedef MetadataTimingCallback = void Function(
  String phase,
  int elapsedMicroseconds,
);

/// Reports an error caught during a metadata operation without aborting
/// fallback handling.
typedef MetadataErrorCallback = void Function(
  String phase,
  Object error,
);

/// Single source of truth for audio-file metadata on every platform.
///
/// Uses `audio_metadata_reader`'s `readAllMetadata` in one single file read so
/// standard tags, extended tags (album artist, track/disc totals, composer,
/// publisher, copyright, ISRC, UPC, comment, explicit, embedded lyrics),
/// ReplayGain, and cover art are all parsed without opening the file twice.
class MetadataDatasource {
  const MetadataDatasource({
    this.onTiming,
    this.onError,
  });

  /// Optional instrumentation callback, invoked after each measured phase.
  final MetadataTimingCallback? onTiming;

  /// Optional error callback, invoked when a metadata read or cover cache
  /// write fails and falls back cleanly.
  final MetadataErrorCallback? onError;

  Future<ExtractedMetadata> read(
    File file, {
    bool extractCover = true,
    bool readReplayGain = true,
    AudioFormat? format,
  }) async {
    try {
      final timingCallback = onTiming;
      final readWatch = timingCallback == null ? null : (Stopwatch()..start());
      final Object tag;
      try {
        tag = amr.readAllMetadata(file, getImage: extractCover);
      } finally {
        if (readWatch != null) {
          readWatch.stop();
          timingCallback?.call(
            'amr.readAllMetadata',
            readWatch.elapsedMicroseconds,
          );
        }
      }

      final bool allowReplayGain =
          readReplayGain && (format == null || _needsReplayGainPass(format));

      if (tag is amr.VorbisMetadata) {
        double? rgTrack;
        double? rgAlbum;
        if (allowReplayGain) {
          if (tag.replayGainTrackGain.isNotEmpty) {
            rgTrack = _parseDbValue(tag.replayGainTrackGain.first);
          }
          if (tag.replayGainAlbumGain.isNotEmpty) {
            rgAlbum = _parseDbValue(tag.replayGainAlbumGain.first);
          }
        }
        return ExtractedMetadata(
          title: _nonEmpty(tag.title.firstOrNull),
          artist: _joinArtists(tag.artist),
          albumArtist: _nonEmpty(
            _lookupCi(tag.unknowns, const ['ALBUMARTIST', 'ALBUM ARTIST']),
          ),
          album: _nonEmpty(tag.album.firstOrNull),
          trackNumber: tag.trackNumber.firstOrNull,
          trackTotal: tag.trackTotal,
          discNumber: tag.discNumber,
          discTotal: tag.discTotal,
          duration: tag.duration ?? Duration.zero,
          genres: _cleanList(tag.genres),
          year: tag.date.firstOrNull?.year,
          coverArtBytes: extractCover ? _extractCoverBytes(tag.pictures) : null,
          replayGainTrackDb: rgTrack,
          replayGainAlbumDb: rgAlbum,
          composer: _joinTextList(tag.composer),
          publisher: _nonEmpty(
            tag.organization.firstOrNull ??
                _lookupCi(tag.unknowns, const ['LABEL', 'PUBLISHER']),
          ),
          copyright: _nonEmpty(tag.copyright.firstOrNull),
          isrc: _nonEmpty(tag.isrc.firstOrNull),
          upc: _nonEmpty(_lookupCi(tag.unknowns, const ['UPC', 'BARCODE'])),
          comment: _nonEmpty(
            tag.comment.firstOrNull ?? tag.description.firstOrNull,
          ),
          isExplicit: _parseExplicit(
            _lookupCi(tag.unknowns, const ['ITUNESADVISORY', 'EXPLICIT']),
          ),
          lyrics: _nonEmpty(tag.lyric),
        );
      }

      if (tag is amr.Mp3Metadata) {
        final int? year = (tag.year != null && tag.year! > 0)
            ? tag.year
            : ((tag.originalReleaseYear != null && tag.originalReleaseYear! > 0)
                ? tag.originalReleaseYear
                : null);
        return ExtractedMetadata(
          title: _nonEmpty(tag.songName),
          artist: _nonEmpty(tag.leadPerformer) ??
              _nonEmpty(tag.bandOrOrchestra) ??
              _nonEmpty(tag.originalArtist),
          albumArtist: _nonEmpty(tag.bandOrOrchestra),
          album: _nonEmpty(tag.album),
          trackNumber: tag.trackNumber,
          trackTotal: tag.trackTotal,
          discNumber:
              tag.discNumber ?? _parsePartOfSet(tag.partOfSet, index: 0),
          discTotal: tag.totalDics ?? _parsePartOfSet(tag.partOfSet, index: 1),
          duration: tag.duration ?? Duration.zero,
          genres: _cleanList(tag.genres),
          year: year,
          coverArtBytes: extractCover ? _extractCoverBytes(tag.pictures) : null,
          replayGainTrackDb: null,
          replayGainAlbumDb: null,
          composer: _nonEmpty(tag.composer),
          publisher: _nonEmpty(tag.publisher),
          copyright: _nonEmpty(tag.copyrightMessage),
          isrc: _nonEmpty(tag.isrc),
          upc: _nonEmpty(
            _lookupCi(tag.customMetadata, const ['UPC', 'BARCODE']),
          ),
          comment: _nonEmpty(
            tag.comments
                .map((c) => c.text)
                .where((t) => t.trim().isNotEmpty)
                .firstOrNull,
          ),
          isExplicit: _parseExplicit(
            _lookupCi(tag.customMetadata, const ['ITUNESADVISORY', 'EXPLICIT']),
          ),
          lyrics: _nonEmpty(tag.lyric),
        );
      }

      if (tag is amr.Mp4Metadata) {
        final cover = tag.picture;
        return ExtractedMetadata(
          title: _nonEmpty(tag.title),
          artist: _nonEmpty(tag.artist),
          albumArtist: null,
          album: _nonEmpty(tag.album),
          trackNumber: tag.trackNumber,
          trackTotal: tag.totalTracks,
          discNumber: tag.discNumber,
          discTotal: tag.totalDiscs,
          duration: tag.duration ?? Duration.zero,
          genres: _singleToList(tag.genre),
          year: tag.year?.year,
          coverArtBytes: extractCover && cover != null ? cover.bytes : null,
          replayGainTrackDb: null,
          replayGainAlbumDb: null,
          composer: null,
          publisher: null,
          copyright: null,
          isrc: null,
          upc: null,
          comment: null,
          isExplicit: null,
          lyrics: _nonEmpty(tag.lyrics),
        );
      }

      if (tag is amr.RiffMetadata) {
        return ExtractedMetadata(
          title: _nonEmpty(tag.title),
          artist: _nonEmpty(tag.artist),
          albumArtist: null,
          album: _nonEmpty(tag.album),
          trackNumber: tag.trackNumber,
          trackTotal: null,
          discNumber: null,
          discTotal: null,
          duration: tag.duration ?? Duration.zero,
          genres: _singleToList(tag.genre),
          year: tag.year?.year,
          coverArtBytes: extractCover ? _extractCoverBytes(tag.pictures) : null,
          replayGainTrackDb: null,
          replayGainAlbumDb: null,
          composer: null,
          publisher: _nonEmpty(tag.publisher),
          copyright: _nonEmpty(tag.copyright),
          isrc: null,
          upc: null,
          comment: _nonEmpty(tag.comment),
          isExplicit: null,
          lyrics: null,
        );
      }

      if (tag is amr.ApeMetadata) {
        return ExtractedMetadata(
          title: _nonEmpty(tag.title),
          artist: _nonEmpty(tag.artist),
          albumArtist: _nonEmpty(tag.albumArtist),
          album: _nonEmpty(tag.album),
          trackNumber: tag.trackNumber,
          trackTotal: tag.trackTotal,
          discNumber: tag.discNumber,
          discTotal: tag.discTotal,
          duration: tag.duration ?? Duration.zero,
          genres: _cleanList(tag.genres),
          year: tag.date?.year,
          coverArtBytes: extractCover ? _extractCoverBytes(tag.pictures) : null,
          replayGainTrackDb: null,
          replayGainAlbumDb: null,
          composer: _nonEmpty(tag.composer),
          publisher: _nonEmpty(
            _lookupCi(tag.unknowns, const ['LABEL', 'PUBLISHER']),
          ),
          copyright: _nonEmpty(tag.copyright),
          isrc: _nonEmpty(_lookupCi(tag.unknowns, const ['ISRC'])),
          upc: _nonEmpty(_lookupCi(tag.unknowns, const ['UPC', 'BARCODE'])),
          comment: _nonEmpty(tag.comment),
          isExplicit: _parseExplicit(
            _lookupCi(tag.unknowns, const ['ITUNESADVISORY', 'EXPLICIT']),
          ),
          lyrics: _nonEmpty(tag.lyric),
        );
      }

      return ExtractedMetadata.empty();
    } catch (e) {
      debugPrint('audio_metadata_reader read failed (${e.runtimeType}).');
      onError?.call('amr.readAllMetadata', e);
      return ExtractedMetadata.empty();
    }
  }

  /// Reads only embedded lyrics on demand in a background isolate (when no
  /// in-process timing/error hooks are attached) without extracting cover bytes
  /// or persisting lyrics into SQLite.
  Future<String?> readEmbeddedLyrics(File file) async {
    if (onTiming == null && onError == null) {
      final filePath = file.path;
      return Isolate.run(() async {
        final meta = await const MetadataDatasource().read(
          File(filePath),
          extractCover: false,
          readReplayGain: false,
        );
        return meta.lyrics;
      });
    }
    final meta = await read(
      file,
      extractCover: false,
      readReplayGain: false,
    );
    return meta.lyrics;
  }

  static final Random _random = Random();

  /// Writes [coverBytes] to the cache as `<coverId>.jpg` and returns its path,
  /// or null when the cover cannot be persisted. Writes go to a temporary file
  /// renamed atomically into place.
  Future<String?> cacheCoverArt({
    required Uint8List coverBytes,
    required String cacheDirectory,
    required String coverId,
  }) async {
    final timingCallback = onTiming;
    final cacheCoverWatch =
        timingCallback == null ? null : (Stopwatch()..start());
    try {
      final outPath = p.join(cacheDirectory, '$coverId.jpg');
      final file = File(outPath);

      if (await file.exists() && await file.length() == coverBytes.length) {
        return outPath;
      }

      await Directory(cacheDirectory).create(recursive: true);

      final tempFile = File('$outPath.${_uniqueSuffix()}.part');
      try {
        await tempFile.writeAsBytes(coverBytes);
        await tempFile.rename(outPath);
        return outPath;
      } catch (e) {
        debugPrint(
          'Failed to write cover art for $coverId (${e.runtimeType}).',
        );
        onError?.call('cacheCoverArt', e);
        await _deleteIfExists(tempFile);
        return null;
      }
    } finally {
      if (cacheCoverWatch != null) {
        cacheCoverWatch.stop();
        timingCallback?.call(
          'cacheCoverArt',
          cacheCoverWatch.elapsedMicroseconds,
        );
      }
    }
  }

  String _uniqueSuffix() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(0x7fffffff)}';

  Future<void> _deleteIfExists(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  static Uint8List? _extractCoverBytes(List<amr.Picture> pictures) {
    if (pictures.isEmpty) {
      return null;
    }
    amr.Picture? front;
    for (final picture in pictures) {
      if (picture.pictureType == amr.PictureType.coverFront) {
        front = picture;
        break;
      }
    }
    return (front ?? pictures.first).bytes;
  }

  static String? _nonEmpty(String? raw) {
    if (raw == null) {
      return null;
    }
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static List<String> _cleanList(List<String> raw) {
    return raw.map((g) => g.trim()).where((g) => g.isNotEmpty).toList();
  }

  static List<String> _singleToList(String? raw) {
    final clean = _nonEmpty(raw);
    return clean == null ? const [] : [clean];
  }

  static String? _joinArtists(List<String> raw) {
    final cleaned = _cleanList(raw);
    if (cleaned.isEmpty) {
      return null;
    }
    if (cleaned.length == 1) {
      return cleaned.first;
    }
    return cleaned.join(' & ');
  }

  static String? _joinTextList(List<String> raw) {
    final cleaned = _cleanList(raw);
    if (cleaned.isEmpty) {
      return null;
    }
    return cleaned.join(', ');
  }

  static String? _lookupCi(
    Map<String, String> map,
    List<String> candidateKeys,
  ) {
    if (map.isEmpty) {
      return null;
    }
    for (final key in candidateKeys) {
      final exact = map[key];
      if (exact != null && exact.trim().isNotEmpty) {
        return exact;
      }
    }
    final lowerCandidates = candidateKeys.map((k) => k.toLowerCase()).toSet();
    for (final entry in map.entries) {
      if (lowerCandidates.contains(entry.key.toLowerCase()) &&
          entry.value.trim().isNotEmpty) {
        return entry.value;
      }
    }
    return null;
  }

  static int? _parsePartOfSet(String? raw, {required int index}) {
    if (raw == null) {
      return null;
    }
    final parts = raw.split('/');
    if (index < 0 || index >= parts.length) {
      return null;
    }
    return int.tryParse(parts[index].trim());
  }

  static bool? _parseExplicit(String? raw) {
    if (raw == null) {
      return null;
    }
    final v = raw.trim().toLowerCase();
    if (v.isEmpty) {
      return null;
    }
    if (v == '1' || v == '4' || v == 'true' || v == 'yes' || v == 'explicit') {
      return true;
    }
    if (v == '0' || v == '2' || v == 'false' || v == 'no' || v == 'clean') {
      return false;
    }
    return null;
  }

  static double? _parseDbValue(String raw) {
    final cleaned = raw.replaceAll(' dB', '').trim();
    return double.tryParse(cleaned);
  }

  static bool _needsReplayGainPass(AudioFormat format) {
    return format == AudioFormat.flac ||
        format == AudioFormat.opus ||
        format == AudioFormat.vorbis;
  }
}

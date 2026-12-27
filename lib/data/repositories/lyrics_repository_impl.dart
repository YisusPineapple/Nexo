import 'dart:io';
import 'package:path/path.dart' as p;

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/lyric_line.dart';
import '../../domain/repositories/lyrics_repository.dart';
import '../../domain/repositories/song_repository.dart';
import '../../domain/value_objects/song_id.dart';
import '../sources/lyrics_parser.dart';
import '../sources/metadata_datasource.dart';

/// Loads synchronized or plain-text lyrics for a song.
///
/// Resolution order:
/// 1. Sidecar lyric files alongside the audio file: `.elrc`, `.srlc`, `.lrc`
///    (case-insensitive extension matching on case-sensitive filesystems).
/// 2. Embedded lyric tags inside the audio file (USLT, Vorbis LYRICS, MP4 ©lyr,
///    APEv2 LYRICS), read on demand without bloating the SQLite database.
class LyricsRepositoryImpl implements LyricsRepository {
  LyricsRepositoryImpl(
    this._songRepository, {
    MetadataDatasource metadataDatasource = const MetadataDatasource(),
  }) : _metadataDatasource = metadataDatasource;

  final SongRepository _songRepository;
  final MetadataDatasource _metadataDatasource;

  static const _sidecarExtensions = <String>[
    '.elrc',
    '.ELRC',
    '.srlc',
    '.SRLC',
    '.lrc',
    '.LRC',
  ];

  @override
  Future<Result<List<LyricLine>, Failure>> getLyrics(SongId songId) async {
    final songResult = await _songRepository.getSongById(songId);
    if (songResult.isErr) {
      return Err(songResult.when(ok: (_) => throw Exception(), err: (e) => e));
    }
    final song = songResult.valueOrNull!;
    final audioPath = song.filePath;

    final dir = p.dirname(audioPath);
    final basename = p.basenameWithoutExtension(audioPath);

    for (final ext in _sidecarExtensions) {
      final candidate = File(p.join(dir, '$basename$ext'));
      if (await candidate.exists()) {
        try {
          final content = await candidate.readAsString();
          return Ok(LyricsParser.parse(content));
        } catch (e) {
          return Err(UnexpectedFailure(
            'Failed to parse lyrics file: $e',
            cause: e,
          ));
        }
      }
    }

    final audioFile = File(audioPath);
    if (!await audioFile.exists()) {
      return const Ok([]);
    }

    final embedded = await _metadataDatasource.readEmbeddedLyrics(audioFile);
    if (embedded == null || embedded.trim().isEmpty) {
      return const Ok([]);
    }

    return Ok(LyricsParser.parse(embedded));
  }
}

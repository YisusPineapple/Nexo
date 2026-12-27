import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/data/repositories/lyrics_repository_impl.dart';
import 'package:nexo/data/sources/metadata_datasource.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/song.dart';
import 'package:nexo/domain/value_objects/artist_id.dart';
import 'package:nexo/domain/value_objects/song_id.dart';
import 'package:path/path.dart' as p;

import '../../domain/repositories/fakes/fake_song_repository.dart';

class _StubMetadataDatasource extends MetadataDatasource {
  const _StubMetadataDatasource(this.embeddedLyrics);
  final String? embeddedLyrics;

  @override
  Future<String?> readEmbeddedLyrics(File file) async => embeddedLyrics;
}

void main() {
  late Directory tempDir;
  late String audioPath;
  late Song song;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nexo_lyrics_repo_test_');
    audioPath = p.join(tempDir.path, 'track.mp3');
    await File('test/fixtures/t9_amr/02_mp3_no_rg.mp3').copy(audioPath);

    song = Song.create(
      id: const SongId(1),
      title: 'Track',
      trackArtistId: const ArtistId('Artist'),
      duration: const Duration(minutes: 2),
      filePath: audioPath,
      format: AudioFormat.mp3,
      fileSizeBytes: 1000,
      dateAddedUtc: DateTime.utc(2026, 1, 1),
    ).valueOrNull!;
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('prefers .elrc over .srlc and .lrc sidecar files', () async {
    await File(p.join(tempDir.path, 'track.lrc'))
        .writeAsString('[00:01.00]From LRC');
    await File(p.join(tempDir.path, 'track.srlc'))
        .writeAsString('[00:02.00]From SRLC');
    await File(p.join(tempDir.path, 'track.elrc'))
        .writeAsString('[00:03.00]From ELRC');

    final repo = LyricsRepositoryImpl(
      FakeSongRepository(initialSongs: [song]),
    );

    final result = await repo.getLyrics(song.id);
    expect(result.isOk, isTrue);
    expect(result.valueOrNull!.single.fullText, 'From ELRC');
  });

  test('uses .srlc when .elrc is absent, preferring it over .lrc', () async {
    await File(p.join(tempDir.path, 'track.lrc'))
        .writeAsString('[00:01.00]From LRC');
    await File(p.join(tempDir.path, 'track.srlc'))
        .writeAsString('[00:02.00]From SRLC');

    final repo = LyricsRepositoryImpl(
      FakeSongRepository(initialSongs: [song]),
    );

    final result = await repo.getLyrics(song.id);
    expect(result.isOk, isTrue);
    expect(result.valueOrNull!.single.fullText, 'From SRLC');
  });

  test('falls back to .lrc when .elrc and .srlc are absent', () async {
    await File(p.join(tempDir.path, 'track.lrc'))
        .writeAsString('[00:01.00]From LRC');

    final repo = LyricsRepositoryImpl(
      FakeSongRepository(initialSongs: [song]),
    );

    final result = await repo.getLyrics(song.id);
    expect(result.isOk, isTrue);
    expect(result.valueOrNull!.single.fullText, 'From LRC');
  });

  test('accepts uppercase .LRC sidecar extension on case-sensitive filesystems',
      () async {
    await File(p.join(tempDir.path, 'track.LRC'))
        .writeAsString('[00:04.00]From UPPER LRC');

    final repo = LyricsRepositoryImpl(
      FakeSongRepository(initialSongs: [song]),
    );

    final result = await repo.getLyrics(song.id);
    expect(result.isOk, isTrue);
    expect(result.valueOrNull!.single.fullText, 'From UPPER LRC');
  });

  test('falls back to embedded lyrics when no sidecar file exists', () async {
    final repo = LyricsRepositoryImpl(
      FakeSongRepository(initialSongs: [song]),
      metadataDatasource:
          const _StubMetadataDatasource('[00:05.00]Embedded line'),
    );

    final result = await repo.getLyrics(song.id);
    expect(result.isOk, isTrue);
    expect(result.valueOrNull!.single.fullText, 'Embedded line');
  });

  test(
      'returns empty list via real isolate readEmbeddedLyrics when neither '
      'sidecar nor embedded lyrics exist', () async {
    final repo = LyricsRepositoryImpl(
      FakeSongRepository(initialSongs: [song]),
    );

    final result = await repo.getLyrics(song.id);
    expect(result.isOk, isTrue);
    expect(result.valueOrNull, isEmpty);
  });
}

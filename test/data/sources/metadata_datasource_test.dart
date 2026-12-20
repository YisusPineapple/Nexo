import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:nexo/data/sources/metadata_datasource.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:path/path.dart' as p;

/// Path to the synthetic T9 fixtures.
const _fixtureDir = 'test/fixtures/t9_amr';

File _fixture(String name) => File('$_fixtureDir/$name');

void main() {
  const datasource = MetadataDatasource();

  // All fixtures are tracked in git and generated deterministically by
  // tool/generate_t9_fixtures.sh. A missing fixture must fail loudly,
  // never skip silently.
  setUpAll(() {
    final required = [
      '01_flac_replaygain.flac',
      '02_mp3_no_rg.mp3',
      '03_mp3_with_rg_tags.mp3',
      '04_sample.m4a',
      '05_sample.opus',
      '06_sample.wav',
      '07_corrupt.mp3',
      '08_sample.ogg',
      '09_sample.aiff',
      '10_with_cover.flac',
    ];
    final missing = required.where((n) => !_fixture(n).existsSync()).toList();
    if (missing.isNotEmpty) {
      fail('T9 fixtures missing: $missing. Run tool/generate_t9_fixtures.sh.');
    }
  });

  group('tag read-back (all formats)', () {
    test('FLAC', () async {
      final meta = await datasource.read(_fixture('01_flac_replaygain.flac'));
      expect(meta.title, 'T9 Fixture');
      expect(meta.artist, 'T9 Fixture Artist');
      expect(meta.album, 'T9 Fixture Album');
      expect(meta.trackNumber, 1);
      expect(meta.year, 2026);
      expect(meta.genres, contains('Test'));
    });

    test('MP3', () async {
      final meta = await datasource.read(_fixture('02_mp3_no_rg.mp3'));
      expect(meta.title, 'T9 Fixture');
      expect(meta.artist, 'T9 Fixture Artist');
      expect(meta.album, 'T9 Fixture Album');
      expect(meta.trackNumber, 1);
      expect(meta.year, 2026);
    });

    test('M4A', () async {
      final meta = await datasource.read(_fixture('04_sample.m4a'));
      expect(meta.title, 'T9 Fixture');
      expect(meta.artist, 'T9 Fixture Artist');
    });

    test('Opus', () async {
      final meta = await datasource.read(_fixture('05_sample.opus'));
      expect(meta.title, 'T9 Fixture');
      expect(meta.artist, 'T9 Fixture Artist');
    });

    test('WAV', () async {
      final meta = await datasource.read(_fixture('06_sample.wav'));
      expect(meta.title, 'T9 Fixture');
    });

    test('OGG Vorbis', () async {
      final meta = await datasource.read(_fixture('08_sample.ogg'));
      expect(meta.title, 'T9 Fixture');
      expect(meta.artist, 'T9 Fixture Artist');
    });

    test('AIFF', () async {
      final meta = await datasource.read(_fixture('09_sample.aiff'));
      expect(meta.title, 'T9 Fixture');
    });
  });

  group('ReplayGain & single-read optimization (T9 / Paso C)', () {
    test('FLAC exposes track + album ReplayGain in one readAllMetadata call',
        () async {
      final phases = <String>[];
      final instrumented = MetadataDatasource(
        onTiming: (phase, _) => phases.add(phase),
      );
      final meta = await instrumented.read(_fixture('01_flac_replaygain.flac'));
      expect(phases, ['amr.readAllMetadata']);
      expect(meta.replayGainTrackDb, closeTo(-3.50, 0.001));
      expect(meta.replayGainAlbumDb, closeTo(-2.10, 0.001));
    });

    test('Opus exposes track + album ReplayGain as double', () async {
      final meta = await datasource.read(_fixture('05_sample.opus'));
      expect(meta.replayGainTrackDb, closeTo(-3.50, 0.001));
      expect(meta.replayGainAlbumDb, closeTo(-2.10, 0.001));
    });

    test('MP3 without tags returns null ReplayGain', () async {
      final meta = await datasource.read(_fixture('02_mp3_no_rg.mp3'));
      expect(meta.replayGainTrackDb, isNull);
      expect(meta.replayGainAlbumDb, isNull);
    });

    test(
        'MP3 WITH ID3v2 ReplayGain tags STILL returns null (P1: '
        'Mp3Metadata does not expose them)', () async {
      final meta = await datasource.read(_fixture('03_mp3_with_rg_tags.mp3'));
      expect(meta.replayGainTrackDb, isNull);
      expect(meta.replayGainAlbumDb, isNull);
    });

    test('M4A returns null ReplayGain (no Mp4Metadata support)', () async {
      final meta = await datasource.read(_fixture('04_sample.m4a'));
      expect(meta.replayGainTrackDb, isNull);
    });

    test('WAV returns null ReplayGain (no RiffMetadata support)', () async {
      final meta = await datasource.read(_fixture('06_sample.wav'));
      expect(meta.replayGainTrackDb, isNull);
    });

    test('AIFF returns null ReplayGain (no RiffMetadata support)', () async {
      final meta = await datasource.read(_fixture('09_sample.aiff'));
      expect(meta.replayGainTrackDb, isNull);
    });

    test('OGG without RG tags returns null', () async {
      final meta = await datasource.read(_fixture('08_sample.ogg'));
      expect(meta.replayGainTrackDb, isNull);
    });

    test(
        'readReplayGain: false omits ReplayGain values while extracting '
        'embedded cover in a single readAllMetadata pass', () async {
      final phases = <String>[];
      final instrumented = MetadataDatasource(
        onTiming: (phase, _) => phases.add(phase),
      );

      final meta = await instrumented.read(
        _fixture('10_with_cover.flac'),
        extractCover: true,
        readReplayGain: false,
        format: AudioFormat.flac,
      );

      expect(phases, ['amr.readAllMetadata']);
      expect(meta.replayGainTrackDb, isNull);
      expect(meta.replayGainAlbumDb, isNull);
      expect(meta.coverArtBytes, isNotNull);
    });

    test(
        'readReplayGain: true with extractCover: false reads ReplayGain '
        'without extracting cover bytes in a single pass', () async {
      final phases = <String>[];
      final instrumented = MetadataDatasource(
        onTiming: (phase, _) => phases.add(phase),
      );

      final meta = await instrumented.read(
        _fixture('10_with_cover.flac'),
        extractCover: false,
        readReplayGain: true,
        format: AudioFormat.flac,
      );

      expect(phases, ['amr.readAllMetadata']);
      expect(meta.replayGainTrackDb, closeTo(-3.50, 0.001));
      expect(meta.replayGainAlbumDb, closeTo(-2.10, 0.001));
      expect(meta.coverArtBytes, isNull);
    });
  });

  group('cover art', () {
    test('extractCover: true returns the embedded JPEG bytes', () async {
      final meta = await datasource.read(_fixture('10_with_cover.flac'));
      expect(meta.coverArtBytes, isNotNull);
      final bytes = meta.coverArtBytes!;
      expect(bytes.length, greaterThan(4));
      expect(bytes[0], 0xFF);
      expect(bytes[1], 0xD8);
    });

    test('extractCover: false returns null even when a cover is embedded',
        () async {
      final meta = await datasource.read(
        _fixture('10_with_cover.flac'),
        extractCover: false,
      );
      expect(meta.coverArtBytes, isNull);
    });

    test('file without cover returns null', () async {
      final meta = await datasource.read(_fixture('01_flac_replaygain.flac'));
      expect(meta.coverArtBytes, isNull);
    });
  });

  group('error handling', () {
    test('corrupt MP3 does not throw; returns empty metadata (title null)',
        () async {
      final meta = await datasource.read(_fixture('07_corrupt.mp3'));
      expect(meta.title, isNull);
      expect(meta.artist, isNull);
      expect(meta.coverArtBytes, isNull);
    });

    test('corrupt MP3 invokes onError callback with phase amr.readAllMetadata',
        () async {
      final errors = <(String phase, Object error)>[];
      final instrumented = MetadataDatasource(
        onError: (phase, error) => errors.add((phase, error)),
      );

      final meta = await instrumented.read(_fixture('07_corrupt.mp3'));

      expect(meta.title, isNull);
      expect(errors.length, 1);
      expect(errors.single.$1, 'amr.readAllMetadata');
    });

    test('format mp3 skips ReplayGain pass', () async {
      final meta = await datasource.read(
        _fixture('03_mp3_with_rg_tags.mp3'),
        format: AudioFormat.mp3,
      );
      expect(meta.replayGainTrackDb, isNull);
    });

    test('format flac keeps ReplayGain pass', () async {
      final meta = await datasource.read(
        _fixture('01_flac_replaygain.flac'),
        format: AudioFormat.flac,
      );
      expect(meta.replayGainTrackDb, closeTo(-3.50, 0.001));
    });
  });

  group('cacheCoverArt (atomic cache writes)', () {
    test(
        'a truncated leftover of an interrupted write is rewritten, not '
        'reused', () async {
      final cacheDir =
          await Directory.systemTemp.createTemp('nexo_cache_cover_');
      addTearDown(() => cacheDir.delete(recursive: true));
      final coverBytes = Uint8List.fromList(List.generate(12, (i) => i));
      final leftover = File(p.join(cacheDir.path, 'cover-under-test.jpg'))
        ..writeAsBytesSync([0, 1]);

      final path = await const MetadataDatasource().cacheCoverArt(
        coverBytes: coverBytes,
        cacheDirectory: cacheDir.path,
        coverId: 'cover-under-test',
      );

      expect(path, leftover.path);
      expect(await File(path!).readAsBytes(), coverBytes);
    });

    test('a failed write leaves no temporary file behind', () async {
      final cacheDir =
          await Directory.systemTemp.createTemp('nexo_cache_cover_');
      addTearDown(() => cacheDir.delete(recursive: true));
      Directory(p.join(cacheDir.path, 'blocked.jpg')).createSync();

      final path = await const MetadataDatasource().cacheCoverArt(
        coverBytes: Uint8List.fromList([1, 2, 3]),
        cacheDirectory: cacheDir.path,
        coverId: 'blocked',
      );

      expect(path, isNull);
      expect(
        cacheDir.listSync().map((e) => p.basename(e.path)).toList(),
        ['blocked.jpg'],
      );
    });

    test('a failed write invokes onError callback with phase cacheCoverArt',
        () async {
      final cacheDir =
          await Directory.systemTemp.createTemp('nexo_cache_cover_');
      addTearDown(() => cacheDir.delete(recursive: true));
      Directory(p.join(cacheDir.path, 'blocked.jpg')).createSync();
      final errors = <(String phase, Object error)>[];

      final path = await MetadataDatasource(
        onError: (phase, error) => errors.add((phase, error)),
      ).cacheCoverArt(
        coverBytes: Uint8List.fromList([1, 2, 3]),
        cacheDirectory: cacheDir.path,
        coverId: 'blocked',
      );

      expect(path, isNull);
      expect(errors.length, 1);
      expect(errors.single.$1, 'cacheCoverArt');
    });
  });
}

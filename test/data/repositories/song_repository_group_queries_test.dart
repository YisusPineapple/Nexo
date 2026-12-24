import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nexo/data/local/app_database.dart';
import 'package:nexo/data/repositories/song_repository_impl.dart';
import 'package:nexo/domain/entities/audio_format.dart';
import 'package:nexo/domain/entities/song_sort_option.dart';
import 'package:nexo/domain/repositories/song_repository.dart';

import '../../domain/repositories/fakes/fake_library_folder_repository.dart';

Future<int> _insertSong(
  AppDatabase db, {
  required String title,
  required String trackArtistId,
  required String filePath,
  List<String> genreNames = const [],
}) {
  return db.into(db.songs).insert(
        SongsCompanion.insert(
          title: title,
          trackArtistId: trackArtistId,
          durationMs: 180000,
          filePath: filePath,
          format: AudioFormat.mp3,
          fileSizeBytes: 1024,
          genreNames: genreNames,
          dateAddedUtcMs: DateTime.utc(2026, 1, 1).millisecondsSinceEpoch,
          sectionKey: Value(title.isEmpty ? '#' : title[0].toUpperCase()),
        ),
      );
}

void main() {
  late AppDatabase db;
  late SongRepositoryImpl repo;
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nexo_group_queries_');
    db = AppDatabase(NativeDatabase.memory());
    repo = SongRepositoryImpl(
      db,
      coverArtCacheDirectory: tempDir.path,
      libraryFolderRepository: FakeLibraryFolderRepository(),
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('genre SQL queries (T5)', () {
    test(
        'exact delimiter matching avoids Pop vs Pop Rock and is case-sensitive',
        () async {
      await _insertSong(
        db,
        title: 'Alpha',
        trackArtistId: 'Artist A',
        filePath: '/music/alpha.mp3',
        genreNames: const ['Pop'],
      );
      await _insertSong(
        db,
        title: 'Beta',
        trackArtistId: 'Artist B',
        filePath: '/music/beta.mp3',
        genreNames: const ['Rock', 'Pop'],
      );
      await _insertSong(
        db,
        title: 'Gamma',
        trackArtistId: 'Artist C',
        filePath: '/music/gamma.mp3',
        genreNames: const ['Pop Rock', 'Synthpop'],
      );
      await _insertSong(
        db,
        title: 'Delta',
        trackArtistId: 'Artist D',
        filePath: '/music/delta.mp3',
        genreNames: const ['pop'],
      );

      final count = await repo.watchSongsCountByGenre('Pop').first;
      expect(count.valueOrNull, 2);

      final page =
          await repo.watchSongsByGenre('Pop', offset: 0, limit: 50).first;
      expect(page.valueOrNull?.map((s) => s.title).toList(), ['Alpha', 'Beta']);

      final lowerCount = await repo.watchSongsCountByGenre('pop').first;
      expect(lowerCount.valueOrNull, 1);

      final full = await repo.getSongsByGenre('Pop');
      expect(full.valueOrNull?.map((s) => s.title).toList(), ['Alpha', 'Beta']);

      expect((await repo.watchSongsCountByGenre('').first).valueOrNull, 0);
      expect(
        (await repo.watchSongsByGenre('', offset: 0, limit: 10).first)
            .valueOrNull,
        isEmpty,
      );
    });

    test(
        'handles SQL wildcard characters in genre name without false positives',
        () async {
      const trickyGenre = r'R&B / 100% Pure_Soul\Mix';
      await _insertSong(
        db,
        title: 'Exact Tricky',
        trackArtistId: 'Artist A',
        filePath: '/music/tricky1.mp3',
        genreNames: const [trickyGenre],
      );
      await _insertSong(
        db,
        title: 'False Positive Candidate',
        trackArtistId: 'Artist B',
        filePath: '/music/tricky2.mp3',
        genreNames: const ['R&B / 100X PureASoul\\Mix'],
      );

      final result = await repo.getSongsByGenre(trickyGenre);
      expect(
        result.valueOrNull?.map((s) => s.title).toList(),
        ['Exact Tricky'],
      );
    });

    test('paginates with LIMIT/OFFSET and reacts to new inserts', () async {
      for (var i = 0; i < 65; i++) {
        final padded = i.toString().padLeft(2, '0');
        await _insertSong(
          db,
          title: 'Track $padded',
          trackArtistId: 'Artist',
          filePath: '/music/g_$padded.mp3',
          genreNames: const ['Electronic'],
        );
      }

      final page0 = await repo
          .watchSongsByGenre('Electronic', offset: 0, limit: 50)
          .first;
      final page1 = await repo
          .watchSongsByGenre('Electronic', offset: 50, limit: 50)
          .first;
      final page2 = await repo
          .watchSongsByGenre('Electronic', offset: 100, limit: 50)
          .first;

      expect(page0.valueOrNull?.length, 50);
      expect(page0.valueOrNull?.first.title, 'Track 00');
      expect(page1.valueOrNull?.length, 15);
      expect(page1.valueOrNull?.last.title, 'Track 64');
      expect(page2.valueOrNull, isEmpty);

      final desc = await repo.getSongsByGenre(
        'Electronic',
        sortOption: SongSortOption.title,
        isAscending: false,
      );
      expect(desc.valueOrNull?.first.title, 'Track 64');

      final emittedCounts = <int>[];
      final sub = repo.watchSongsCountByGenre('Electronic').listen((res) {
        emittedCounts.add(res.valueOrNull!);
      });
      await pumpEventQueue();
      expect(emittedCounts.last, 65);

      await _insertSong(
        db,
        title: 'Track 65',
        trackArtistId: 'Artist',
        filePath: '/music/g_65.mp3',
        genreNames: const ['Electronic'],
      );
      await pumpEventQueue();
      expect(emittedCounts.last, 66);
      await sub.cancel();
    });
  });

  group('multi-artist SQL + splitter queries (T5)', () {
    test('separates all, main, and collaboration without false positives',
        () async {
      await _insertSong(
        db,
        title: 'Around the World',
        trackArtistId: 'Daft Punk',
        filePath: '/music/daft1.mp3',
      );
      await _insertSong(
        db,
        title: 'Get Lucky',
        trackArtistId: 'Daft Punk feat. Pharrell',
        filePath: '/music/daft2.mp3',
      );
      await _insertSong(
        db,
        title: 'Stronger Collab',
        trackArtistId: 'Kanye West & Daft Punk',
        filePath: '/music/daft3.mp3',
      );
      await _insertSong(
        db,
        title: 'Self Feature Edge',
        trackArtistId: 'Daft Punk feat. Daft Punk',
        filePath: '/music/daft4.mp3',
      );
      await _insertSong(
        db,
        title: 'Different Artist',
        trackArtistId: 'Daft Punky',
        filePath: '/music/daft5.mp3',
      );
      await _insertSong(
        db,
        title: 'Ed Solo',
        trackArtistId: 'Ed',
        filePath: '/music/ed1.mp3',
      );
      await _insertSong(
        db,
        title: 'Ed Sheeran Track',
        trackArtistId: 'Ed Sheeran',
        filePath: '/music/ed2.mp3',
      );

      final all = await repo.getSongsByMultiArtist(
        'Daft Punk',
        role: MultiArtistRole.all,
      );
      expect(all.valueOrNull?.map((s) => s.title).toList(), [
        'Around the World',
        'Get Lucky',
        'Self Feature Edge',
        'Stronger Collab',
      ]);

      final main = await repo.getSongsByMultiArtist(
        'Daft Punk',
        role: MultiArtistRole.main,
      );
      expect(main.valueOrNull?.map((s) => s.title).toList(), [
        'Around the World',
        'Get Lucky',
        'Self Feature Edge',
      ]);

      final collab = await repo.getSongsByMultiArtist(
        'Daft Punk',
        role: MultiArtistRole.collaboration,
      );
      expect(
        collab.valueOrNull?.map((s) => s.title).toList(),
        ['Stronger Collab'],
      );

      final edOnly = await repo.getSongsByMultiArtist('Ed');
      expect(edOnly.valueOrNull?.map((s) => s.title).toList(), ['Ed Solo']);
    });

    test(
        'handles slashes, apostrophes, diacritics, FTS keywords, and '
        'punctuation-only artist names', () async {
      await _insertSong(
        db,
        title: 'Back in Black',
        trackArtistId: 'AC/DC',
        filePath: '/music/acdc.mp3',
      );
      await _insertSong(
        db,
        title: 'R&B Jam',
        trackArtistId: 'R&B Collective',
        filePath: '/music/rnb.mp3',
      );
      await _insertSong(
        db,
        title: 'Welcome to the Jungle',
        trackArtistId: "Guns N' Roses",
        filePath: '/music/gnr.mp3',
      );
      await _insertSong(
        db,
        title: 'Halo',
        trackArtistId: 'Beyoncé',
        filePath: '/music/beyonce1.mp3',
      );
      await _insertSong(
        db,
        title: 'Ascii Variant',
        trackArtistId: 'Beyonce',
        filePath: '/music/beyonce2.mp3',
      );
      await _insertSong(
        db,
        title: 'Keyword Track',
        trackArtistId: 'NOT AND OR',
        filePath: '/music/kw.mp3',
      );
      await _insertSong(
        db,
        title: 'Punctuation Track',
        trackArtistId: '!!!',
        filePath: '/music/punct.mp3',
      );

      expect(
        (await repo.getSongsByMultiArtist('AC/DC'))
            .valueOrNull
            ?.map((s) => s.title),
        ['Back in Black'],
      );
      expect(
        (await repo.getSongsByMultiArtist('R&B')).valueOrNull,
        isEmpty,
      );
      expect(
        (await repo.getSongsByMultiArtist("Guns N' Roses"))
            .valueOrNull
            ?.map((s) => s.title),
        ['Welcome to the Jungle'],
      );
      expect(
        (await repo.getSongsByMultiArtist('Beyoncé'))
            .valueOrNull
            ?.map((s) => s.title),
        ['Halo'],
      );
      expect(
        (await repo.getSongsByMultiArtist('NOT AND OR'))
            .valueOrNull
            ?.map((s) => s.title),
        ['Keyword Track'],
      );
      expect(
        (await repo.getSongsByMultiArtist('!!!'))
            .valueOrNull
            ?.map((s) => s.title),
        ['Punctuation Track'],
      );
    });

    test('paginates multi-artist results and reacts to updates', () async {
      for (var i = 0; i < 65; i++) {
        final padded = i.toString().padLeft(2, '0');
        await _insertSong(
          db,
          title: 'Song $padded',
          trackArtistId: i.isEven ? 'Lead Artist' : 'Lead Artist feat. Guest',
          filePath: '/music/ma_$padded.mp3',
        );
      }

      final countRes = await repo
          .watchSongsCountByMultiArtist('Lead Artist',
              role: MultiArtistRole.all)
          .first;
      expect(countRes.valueOrNull, 65);

      final page0 = await repo
          .watchSongsByMultiArtist(
            'Lead Artist',
            role: MultiArtistRole.all,
            offset: 0,
            limit: 50,
          )
          .first;
      final page1 = await repo
          .watchSongsByMultiArtist(
            'Lead Artist',
            role: MultiArtistRole.all,
            offset: 50,
            limit: 50,
          )
          .first;

      expect(page0.valueOrNull?.length, 50);
      expect(page0.valueOrNull?.first.title, 'Song 00');
      expect(page1.valueOrNull?.length, 15);
      expect(page1.valueOrNull?.last.title, 'Song 64');
    });
  });
}

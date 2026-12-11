import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import '../../core/error/failures.dart';
import '../../core/utils/crash_logger.dart';
import '../../core/utils/artist_splitter.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/audio_format.dart';
import '../../domain/entities/library_aggregates.dart';
import '../../domain/entities/song.dart';
import '../../domain/entities/song_sort_option.dart';
import '../../domain/repositories/library_folder_repository.dart';
import '../../domain/repositories/song_repository.dart';
import '../../domain/value_objects/album_id.dart';
import '../../domain/value_objects/artist_id.dart';
import '../../domain/value_objects/song_id.dart';
import '../local/app_database.dart';
import '../local/converters/string_list_converter.dart';
import '../local/mappers/song_mapper.dart';
import '../sources/audio_file_scanner.dart';
import '../sources/metadata_datasource.dart';

/// Content-addressed cache key for a cover image.
///
/// SHA-256 over the raw image bytes, lowercase hex. This is stable
/// across isolates AND across process restarts, so two songs whose
/// audio files embed the exact same image share one cached `.jpg`.
///
/// The previous implementation used
/// `'${album}_${albumArtist}'.hashCode.toRadixString(16)` — Dart's
/// `String.hashCode` is NOT stable across isolates or across runs
/// (the seed is per-isolate and per-process), which caused:
///   * duplicate files written by parallel extraction isolates during
///     a single scan (each isolate had its own seed),
///   * new duplicates on every app restart (new seed each process),
///   * collisions when `album == null` (every album-less song hashed
///     the literal `'unknown_<artist>'`, potentially many distinct
///     covers mapped to one file).
///
/// See ARCHITECTURE.md §2.5 for the full diagnosis and the measured
/// impact on the target device.
String computeCoverId(Uint8List coverBytes) {
  return sha256.convert(coverBytes).toString();
}

/// Fallback artist string used when a metadata read yields no artist.
///
/// Kept as a single file-level constant because it participates in TWO
/// contracts that must not drift:
///   1. [_buildSong] writes it as the default `trackArtistId`.
///   2. [SongRepositoryImpl.refreshFallbackMetadata] queries for it to
///      identify rows that look like a never-successful metadata read.
/// If these two ever disagreed, the recovery pass would silently stop
/// seeing affected rows — hence the shared symbol instead of a literal.
const _fallbackArtistName = 'Unknown Artist';

/// Seam for spawning background cover extraction workers.
/// Defaults to `Isolate.spawn(_workerIsolateEntry, ...)` in production;
/// tests supply a synthetic spawner to drive batching and timing without
/// touching real audio files or isolates.
typedef CoverWorkerSpawner = Future<void> Function(
  List<(String path, AudioFormat format)> files,
  String coverArtCacheDirectory,
  SendPort sendPort,
);

/// Outcome of one cover extraction, keyed by file path in the cover flush.
/// [hasNoCover] is true only when the file carries no embedded picture.
typedef _CoverUpdate = ({String? coverArtPath, bool hasNoCover});

sealed class _IndexingMessage {
  const _IndexingMessage();
}

final class _IndexingProgress extends _IndexingMessage {
  const _IndexingProgress(this.current, this.total, this.song);
  final int current;
  final int total;
  final Song? song;
}

final class _IndexingProfile extends _IndexingMessage {
  const _IndexingProfile({
    required this.readMetadataMicroseconds,
    required this.readMetadataCalls,
    required this.readAllMetadataMicroseconds,
    required this.readAllMetadataCalls,
    required this.cacheCoverArtMicroseconds,
    required this.cacheCoverArtCalls,
  });

  final int readMetadataMicroseconds;
  final int readMetadataCalls;
  final int readAllMetadataMicroseconds;
  final int readAllMetadataCalls;
  final int cacheCoverArtMicroseconds;
  final int cacheCoverArtCalls;
}

final class _IndexingDone extends _IndexingMessage {
  const _IndexingDone();
}

final class _IndexingFailed extends _IndexingMessage {
  const _IndexingFailed(this.message);
  final String message;
}

class _WorkerTimingAccumulator {
  int readMetadataMicroseconds = 0;
  int readMetadataCalls = 0;
  int readAllMetadataMicroseconds = 0;
  int readAllMetadataCalls = 0;
  int cacheCoverArtMicroseconds = 0;
  int cacheCoverArtCalls = 0;

  void record(String phase, int elapsedMicroseconds) {
    switch (phase) {
      case 'amr.readMetadata':
        readMetadataMicroseconds += elapsedMicroseconds;
        readMetadataCalls++;
        break;
      case 'amr.readAllMetadata':
        readAllMetadataMicroseconds += elapsedMicroseconds;
        readAllMetadataCalls++;
        break;
      case 'cacheCoverArt':
        cacheCoverArtMicroseconds += elapsedMicroseconds;
        cacheCoverArtCalls++;
        break;
    }
  }

  _IndexingProfile snapshot() {
    return _IndexingProfile(
      readMetadataMicroseconds: readMetadataMicroseconds,
      readMetadataCalls: readMetadataCalls,
      readAllMetadataMicroseconds: readAllMetadataMicroseconds,
      readAllMetadataCalls: readAllMetadataCalls,
      cacheCoverArtMicroseconds: cacheCoverArtMicroseconds,
      cacheCoverArtCalls: cacheCoverArtCalls,
    );
  }
}

class _ScanPhaseTotals {
  int microseconds = 0;
  int calls = 0;
  int filesProcessed = 0;

  void add({
    required int elapsedMicroseconds,
    required int callCount,
    required int processedFiles,
  }) {
    microseconds += elapsedMicroseconds;
    calls += callCount;
    filesProcessed += processedFiles;
  }
}

class _ScanProfile {
  static const phases = <String>[
    'walk',
    'amr.readMetadata',
    'amr.readAllMetadata',
    'cacheCoverArt',
    'flushBatch',
  ];

  final Map<String, _ScanPhaseTotals> _totals = {
    for (final phase in phases) phase: _ScanPhaseTotals(),
  };

  void add(
    String phase, {
    required int elapsedMicroseconds,
    required int calls,
    required int filesProcessed,
  }) {
    _totals[phase]!.add(
      elapsedMicroseconds: elapsedMicroseconds,
      callCount: calls,
      processedFiles: filesProcessed,
    );
  }

  void addWorkerProfile(_IndexingProfile snapshot) {
    add(
      'amr.readMetadata',
      elapsedMicroseconds: snapshot.readMetadataMicroseconds,
      calls: snapshot.readMetadataCalls,
      filesProcessed: snapshot.readMetadataCalls,
    );
    add(
      'amr.readAllMetadata',
      elapsedMicroseconds: snapshot.readAllMetadataMicroseconds,
      calls: snapshot.readAllMetadataCalls,
      filesProcessed: snapshot.readAllMetadataCalls,
    );
    add(
      'cacheCoverArt',
      elapsedMicroseconds: snapshot.cacheCoverArtMicroseconds,
      calls: snapshot.cacheCoverArtCalls,
      filesProcessed: snapshot.cacheCoverArtCalls,
    );
  }

  void log(
    String pass, {
    required int wallMilliseconds,
    required int workers,
  }) {
    for (final phase in phases) {
      final totals = _totals[phase]!;
      CrashLogger.logEvent(
        'scan_profile',
        'pasada=$pass fase=$phase '
            'ms_acumulados=${(totals.microseconds / 1000).toStringAsFixed(3)} '
            'llamadas=${totals.calls} '
            'archivos_procesados=${totals.filesProcessed}',
      );
    }
    CrashLogger.logEvent(
      'scan_profile',
      'pasada=$pass fase=total '
          'wall_ms=$wallMilliseconds workers=$workers',
    );
  }
}

class _WorkerArgs {
  const _WorkerArgs({
    required this.files,
    required this.coverArtCacheDirectory,
    required this.sendPort,
    required this.extractCover,
  });
  final List<(String path, AudioFormat format)> files;
  final String coverArtCacheDirectory;
  final SendPort sendPort;
  final bool extractCover;
}

String _computeSectionKey(String raw) {
  if (raw.isEmpty) return '#';
  final firstChar = raw.trim().characters.first.toUpperCase();

  if (RegExp(r'[0-9]').hasMatch(firstChar)) {
    return '#';
  }

  const withDia = 'ÀÁÂÃÄÅÈÉÊËÌÍÎÏÒÓÔÕÖÙÚÛÜÑ';
  const withoutDia = 'AAAAAAEEEEIIIIOOOOOUUUUN';
  final diaIndex = withDia.indexOf(firstChar);
  if (diaIndex != -1) {
    return withoutDia[diaIndex];
  }

  if (RegExp(r'[A-ZА-Я]').hasMatch(firstChar)) {
    return firstChar;
  }

  return '#';
}

Future<void> _workerIsolateEntry(_WorkerArgs args) async {
  final workerTiming = _WorkerTimingAccumulator();
  final metadataReader = MetadataDatasource(onTiming: workerTiming.record);
  late final Object completionMessage;

  try {
    for (final (path, format) in args.files) {
      Song? song;
      try {
        song = await _buildSong(
          path,
          format,
          metadataReader: metadataReader,
          coverArtCacheDirectory: args.coverArtCacheDirectory,
          extractCover: args.extractCover,
        );
      } catch (_) {}

      if (args.extractCover) {
        args.sendPort.send({
          'filePath': song?.filePath,
          'path': song?.coverArtPath,
          'hasNoCover': song?.hasNoCover ?? false,
        });
        await Future.delayed(const Duration(milliseconds: 10));
      } else {
        args.sendPort.send(_IndexingProgress(0, 0, song));
      }
    }
    completionMessage = args.extractCover ? 'DONE' : const _IndexingDone();
  } catch (e) {
    if (!args.extractCover) {
      completionMessage = _IndexingFailed(e.toString());
    } else {
      completionMessage = 'DONE';
    }
  }

  // The profile must arrive before the terminal message closes the receiver.
  args.sendPort.send(workerTiming.snapshot());
  args.sendPort.send(completionMessage);
}

Future<Song?> _buildSong(
  String path,
  AudioFormat format, {
  required MetadataDatasource metadataReader,
  required String coverArtCacheDirectory,
  required bool extractCover,
}) async {
  final file = File(path);
  final stat = await file.stat();

  const placeholderId = SongId(0);

  String title = p.basenameWithoutExtension(path);
  String artist = _fallbackArtistName;
  String? album;
  int? trackNumber;
  int? discNumber;
  Duration duration = Duration.zero;
  List<String> genres = const [];
  int? year;
  String? coverArtPath;
  bool hasNoCover = false;
  double? replayGainTrackDb;
  double? replayGainAlbumDb;

  try {
    final extracted = await metadataReader.read(
      file,
      extractCover: extractCover,
      readReplayGain: !extractCover,
      format: format,
    );
    title = extracted.title ?? title;
    artist = extracted.artist ?? artist;
    album = extracted.album;
    trackNumber = extracted.trackNumber;
    discNumber = extracted.discNumber;
    duration = extracted.duration;
    genres = extracted.genres;
    year = extracted.year;

    // A song has no cover only when its file carries no picture. A picture
    // that fails to persist below must stay retryable.
    hasNoCover = extractCover && extracted.coverArtBytes == null;

    replayGainTrackDb = extracted.replayGainTrackDb;
    replayGainAlbumDb = extracted.replayGainAlbumDb;

    if (extractCover && extracted.coverArtBytes != null) {
      // T3: content-addressed cache key. SHA-256 over the raw image
      // bytes is stable across isolates and across runs — see
      // [computeCoverId]'s docstring and ARCHITECTURE.md §2.5 for why
      // the previous `String.hashCode`-based key was wrong.
      coverArtPath = await metadataReader.cacheCoverArt(
        coverBytes: extracted.coverArtBytes!,
        cacheDirectory: coverArtCacheDirectory,
        coverId: computeCoverId(extracted.coverArtBytes!),
      );
    }
  } catch (e) {
    debugPrint('Metadata read failed for $path: $e');
  }

  return Song.create(
    id: placeholderId,
    title: title,
    trackArtistId: ArtistId(artist),
    albumId: album == null ? null : AlbumId(album),
    trackNumber: trackNumber,
    discNumber: discNumber,
    duration: duration,
    filePath: path,
    format: format,
    fileSizeBytes: stat.size,
    genreNames: genres,
    year: year,
    coverArtPath: coverArtPath,
    replayGainTrackDb: replayGainTrackDb,
    replayGainAlbumDb: replayGainAlbumDb,
    dateAddedUtc: DateTime.now().toUtc(),
    hasNoCover: hasNoCover,
    sectionKey: _computeSectionKey(title),
  ).valueOrNull;
}

typedef _ArtistIsolateArgs = ({
  List<(String trackArtistId, String? albumId, String? coverArtPath)> data,
  ArtistSortOption sortOption,
  bool isAscending,
});

List<Artist> _computeArtists(_ArtistIsolateArgs args) {
  final map = <String,
      ({
    String displayName,
    int songCount,
    Set<String> albums,
    int collabCount,
    String? coverArtPath
  })>{};

  for (final row in args.data) {
    final trackArtistId = row.$1;
    final albumId = row.$2;
    final coverArtPath = row.$3;

    final individuals = splitArtists(trackArtistId);
    final isCollab = individuals.length > 1;

    for (final artist in individuals) {
      final key = normalizeArtist(artist);
      if (key.isEmpty) continue;

      if (!map.containsKey(key)) {
        map[key] = (
          displayName: artist,
          songCount: 0,
          albums: <String>{},
          collabCount: 0,
          coverArtPath: null
        );
      }
      final entry = map[key]!;
      final updatedAlbums = entry.albums.toSet();
      if (albumId != null) updatedAlbums.add(albumId);

      map[key] = (
        displayName: entry.displayName,
        songCount: entry.songCount + 1,
        albums: updatedAlbums,
        collabCount: entry.collabCount + (isCollab ? 1 : 0),
        coverArtPath: entry.coverArtPath ?? coverArtPath,
      );
    }
  }

  final list = map.values
      .map((e) => Artist(
            name: e.displayName,
            songCount: e.songCount,
            albumCount: e.albums.where((a) => a.isNotEmpty).length,
            collaborationCount: e.collabCount,
            coverArtPath: e.coverArtPath,
          ))
      .toList();

  list.sort((a, b) {
    int res;
    switch (args.sortOption) {
      case ArtistSortOption.name:
        res = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        break;
      case ArtistSortOption.songCount:
        res = a.songCount.compareTo(b.songCount);
        break;
      case ArtistSortOption.albumCount:
        res = a.albumCount.compareTo(b.albumCount);
        break;
    }
    return args.isAscending ? res : -res;
  });
  return list;
}

List<Genre> _computeGenres(List<String> rawGenresList) {
  final map = <String, int>{};
  const converter = StringListConverter();

  for (final genreString in rawGenresList) {
    final genres = converter.fromSql(genreString);
    for (final genre in genres) {
      map[genre] = (map[genre] ?? 0) + 1;
    }
  }

  final list =
      map.entries.map((e) => Genre(name: e.key, songCount: e.value)).toList();
  list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return list;
}

List<FolderSummary> _computeFolders(List<String> filePaths) {
  final map = <String, int>{};
  for (final path in filePaths) {
    final dir = p.dirname(path);
    map[dir] = (map[dir] ?? 0) + 1;
  }

  final list = map.entries
      .map((e) => FolderSummary(
          path: e.key, name: p.basename(e.key), songCount: e.value))
      .toList();

  list.sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
  return list;
}

Future<void> _defaultCoverWorkerSpawner(
  List<(String path, AudioFormat format)> files,
  String coverArtCacheDirectory,
  SendPort sendPort,
) async {
  await Isolate.spawn(
    _workerIsolateEntry,
    _WorkerArgs(
      files: files,
      coverArtCacheDirectory: coverArtCacheDirectory,
      sendPort: sendPort,
      extractCover: true,
    ),
  );
}

class SongRepositoryImpl implements SongRepository {
  SongRepositoryImpl(
    this._db, {
    required String coverArtCacheDirectory,
    required LibraryFolderRepository libraryFolderRepository,
    SongMapper mapper = const SongMapper(),
    bool enableBackgroundCoverExtraction = true,
    CoverWorkerSpawner? coverWorkerSpawner,
  })  : _coverArtCacheDirectory = coverArtCacheDirectory,
        _libraryFolderRepository = libraryFolderRepository,
        _mapper = mapper,
        _enableBackgroundCoverExtraction = enableBackgroundCoverExtraction,
        _coverWorkerSpawner = coverWorkerSpawner;

  final AppDatabase _db;
  final String _coverArtCacheDirectory;
  final LibraryFolderRepository _libraryFolderRepository;
  final SongMapper _mapper;

  /// Test seam, not a product flag. `true` in every production
  /// construction site; the only callers that pass `false` are unit
  /// tests.
  ///
  /// Mirrors the injectable `Random?` seam on `ShuffleQueueUseCase` —
  /// a constructor parameter that exists to make behavior
  /// deterministic under test, with no production caller supplying a
  /// non-default value.
  final bool _enableBackgroundCoverExtraction;
  final CoverWorkerSpawner? _coverWorkerSpawner;

  bool _isScanning = false;
  bool _isExtractingCovers = false;

  // Shared across all SongRepositoryImpl instances in the isolate (e.g.
  // main()'s T9 recovery instance and Riverpod's songRepositoryProvider)
  // so backup restore can cancel active background writes before closing _db.
  static int _restoreCancelEpoch = 0;
  static final List<VoidCallback> _activeCancelCallbacks = <VoidCallback>[];
  static final Set<Future<void>> _inFlightDbWrites = <Future<void>>{};

  static Future<T> _trackDbWrite<T>(Future<T> Function() action) async {
    final future = action();
    _inFlightDbWrites.add(future);
    try {
      return await future;
    } finally {
      _inFlightDbWrites.remove(future);
    }
  }

  static const int _maxSearchResults = 500;
  static const int _coverBatchSize = 50;
  static const Duration _coverFlushInterval = Duration(milliseconds: 500);

  @visibleForTesting
  bool get isExtractingCoversForTest => _isExtractingCovers;

  @visibleForTesting
  Future<void> startBackgroundCoverExtractionForTest() =>
      _startBackgroundCoverExtraction();

  @override
  Future<void> cancelBackgroundWork() async {
    _restoreCancelEpoch++;
    final callbacks = List<VoidCallback>.of(_activeCancelCallbacks);
    for (final cancel in callbacks) {
      cancel();
    }
    final pending = List<Future<void>>.of(_inFlightDbWrites);
    if (pending.isNotEmpty) {
      await Future.wait(pending).timeout(
        const Duration(seconds: 5),
        onTimeout: () => const <void>[],
      );
    }
  }

  @override
  Future<Result<void, Failure>> clearCoverArtCache() async {
    if (_isScanning) {
      return const Err(
        ValidationFailure(
          'Cannot clear cover art cache while a library scan is in progress.',
        ),
      );
    }

    if (_isExtractingCovers) {
      await cancelBackgroundWork();
    }

    try {
      await _trackDbWrite(() {
        return (_db.update(_db.songs)
              ..where(
                (t) => t.coverArtPath.isNotNull() | t.hasNoCover.equals(true),
              ))
            .write(
          const SongsCompanion(
            coverArtPath: Value(null),
            hasNoCover: Value(false),
          ),
        );
      });

      final dir = Directory(_coverArtCacheDirectory);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }

      return const Ok(null);
    } catch (e) {
      return Err(
        UnexpectedFailure('Failed to clear cover art cache.', cause: e),
      );
    }
  }

  @override
  Future<Result<void, Failure>> indexDirectories(
    List<String> directoryPaths, {
    void Function(int current, int total)? onProgress,
  }) async {
    return _scanAndPersist(directoryPaths, onProgress: onProgress);
  }

  @override
  Future<Result<void, Failure>> refresh({
    void Function(int current, int total)? onProgress,
  }) async {
    final foldersResult = await _libraryFolderRepository.getIndexedFolders();
    if (foldersResult.isErr) {
      return Err(
        foldersResult.when(ok: (_) => throw Exception(), err: (e) => e),
      );
    }
    final paths = foldersResult.valueOrNull!.map((f) => f.path).toList();
    return _scanAndPersist(paths, onProgress: onProgress);
  }

  Future<Result<void, Failure>> _scanAndPersist(
    List<String> directoryPaths, {
    void Function(int current, int total)? onProgress,
  }) async {
    if (_isScanning) {
      return const Err(
          ValidationFailure('A scan is already in progress. Please wait.'));
    }
    _isScanning = true;
    final startEpoch = _restoreCancelEpoch;

    final excludedResult = await _libraryFolderRepository.getExcludedFolders();
    final excludedPaths =
        excludedResult.valueOrNull?.map((e) => e.path).toSet() ?? {};

    if (_restoreCancelEpoch != startEpoch) {
      _isScanning = false;
      return const Err(
        ValidationFailure('Scan cancelled for backup restore.'),
      );
    }

    onProgress?.call(0, 0);
    final wallWatch = Stopwatch()..start();
    final scanProfile = _ScanProfile();
    final scannerProfile = AudioFileScannerProfile();
    final scanner = AudioFileScanner(profile: scannerProfile);
    final allFiles = <(String, AudioFormat)>[];

    for (final dir in directoryPaths) {
      await for (final file
          in scanner.scan(dir, excludedPaths: excludedPaths)) {
        if (_restoreCancelEpoch != startEpoch) {
          _isScanning = false;
          wallWatch.stop();
          return const Err(
            ValidationFailure('Scan cancelled for backup restore.'),
          );
        }
        allFiles.add(file);
        onProgress?.call(allFiles.length, 0);
      }
    }

    scanProfile.add(
      'walk',
      elapsedMicroseconds: scannerProfile.elapsedMicroseconds,
      calls: scannerProfile.calls,
      filesProcessed: scannerProfile.filesProcessed,
    );

    if (allFiles.isEmpty) {
      _isScanning = false;
      wallWatch.stop();
      scanProfile.log(
        'scan',
        wallMilliseconds: wallWatch.elapsedMilliseconds,
        workers: 0,
      );
      return const Ok(null);
    }

    return _reparseAndUpsert(
      allFiles,
      onProgress: onProgress,
      profile: scanProfile,
      pass: 'scan',
      wallWatch: wallWatch,
      cancelEpoch: startEpoch,
    );
  }

  /// Shared tail for any "reparse these files and upsert by filePath"
  /// operation. Spawns [_workerIsolateEntry] workers in the non-cover
  /// mode (each worker sends the full `Song` back over
  /// `_IndexingProgress`), flushes parsed songs in batches via
  /// upsert-by-filePath, and clears [_isScanning] on completion.
  ///
  /// Callers own the [_isScanning] guard entry — this method does NOT
  /// check it. It DOES clear it via `finish()`. That split exists so
  /// [refreshFallbackMetadata] and [_scanAndPersist] can share the
  /// spawn/flush machinery without duplicating the guard contract that
  /// callers are individually responsible for.
  ///
  /// The isolate protocol and upsert semantics are identical whether
  /// [allFiles] came from walking directories or from a targeted DB
  /// query — the workers don't know or care.
  ///
  /// On a successful completion, `finish()` also fires
  /// [_startBackgroundCoverExtraction] (unless
  /// [_enableBackgroundCoverExtraction] is false, which is test-only).
  /// The cover pass already operates on the full `songs` table rather
  /// than on the batch just processed, so it is the correct follow-up
  /// for *any* successful reparse — including [refreshFallbackMetadata]'s
  /// recovery pass, whose whole purpose includes repopulating covers
  /// that the pre-T9 TagLib failure left null.
  ///
  Future<Result<void, Failure>> _reparseAndUpsert(
    List<(String, AudioFormat)> allFiles, {
    void Function(int current, int total)? onProgress,
    required _ScanProfile profile,
    required String pass,
    Stopwatch? wallWatch,
    required int cancelEpoch,
  }) async {
    final passWallWatch = wallWatch ?? (Stopwatch()..start());
    final workerCount = math.min(Platform.numberOfProcessors, 4);
    final effectiveWorkerCount = math.min(workerCount, allFiles.length).toInt();
    final chunkSize = (allFiles.length / workerCount).ceil();

    final completer = Completer<Result<void, Failure>>();
    final batchSongs = <Song>[];
    final ports = <ReceivePort>[];
    int activeWorkers = workerCount;
    int processedCount = 0;
    final totalCount = allFiles.length;

    Future<void> flushBatch() async {
      if (batchSongs.isEmpty || _restoreCancelEpoch != cancelEpoch) {
        batchSongs.clear();
        return;
      }
      final toInsert = List<Song>.of(batchSongs);
      batchSongs.clear();
      final flushWatch = Stopwatch()..start();
      try {
        await _trackDbWrite(() async {
          final paths = toInsert.map((s) => s.filePath).toList();
          final existingRows = await (_db.selectOnly(_db.songs)
                ..addColumns([_db.songs.filePath, _db.songs.fileSizeBytes])
                ..where(_db.songs.filePath.isIn(paths)))
              .get();
          final existingSizes = <String, int>{
            for (final row in existingRows)
              row.read(_db.songs.filePath)!: row.read(_db.songs.fileSizeBytes)!,
          };

          await _db.batch((batch) {
            for (final song in toInsert) {
              final existingSize = existingSizes[song.filePath];
              final resetHasNoCover =
                  existingSize != null && existingSize != song.fileSizeBytes;
              batch.insert(
                _db.songs,
                _mapper.toCompanionForUpsert(song),
                onConflict: DoUpdate(
                  (_) => _mapper.toScannerUpdateCompanion(
                    song,
                    resetHasNoCover: resetHasNoCover,
                  ),
                  target: [_db.songs.filePath],
                ),
              );
            }
          });
        });
      } finally {
        flushWatch.stop();
        profile.add(
          'flushBatch',
          elapsedMicroseconds: flushWatch.elapsedMicroseconds,
          calls: 1,
          filesProcessed: toInsert.length,
        );
      }
    }

    late final VoidCallback cancelCallback;

    void finish(Result<void, Failure> result) {
      if (!completer.isCompleted) {
        _activeCancelCallbacks.remove(cancelCallback);
        for (final port in ports) {
          port.close();
        }
        _isScanning = false;
        passWallWatch.stop();
        profile.log(
          pass,
          wallMilliseconds: passWallWatch.elapsedMilliseconds,
          workers: effectiveWorkerCount,
        );
        completer.complete(result);
        if (result.isOk &&
            _enableBackgroundCoverExtraction &&
            _restoreCancelEpoch == cancelEpoch) {
          unawaited(_startBackgroundCoverExtraction());
        }
      }
    }

    cancelCallback = () {
      batchSongs.clear();
      finish(
        const Err(ValidationFailure('Scan cancelled for backup restore.')),
      );
    };
    _activeCancelCallbacks.add(cancelCallback);

    if (_restoreCancelEpoch != cancelEpoch) {
      cancelCallback();
      return await completer.future;
    }

    for (var i = 0; i < workerCount; i++) {
      final start = i * chunkSize;
      if (start >= allFiles.length) {
        activeWorkers--;
        continue;
      }
      final end = math.min(start + chunkSize, allFiles.length);
      final chunk = allFiles.sublist(start, end);

      final receivePort = ReceivePort();
      ports.add(receivePort);

      receivePort.listen((rawMessage) async {
        if (_restoreCancelEpoch != cancelEpoch) {
          cancelCallback();
          return;
        }
        try {
          switch (rawMessage) {
            case final _IndexingProfile profileMessage:
              profile.addWorkerProfile(profileMessage);
            case _IndexingProgress(:final song):
              if (song != null) {
                batchSongs.add(song);
                if (batchSongs.length >= 100) {
                  await flushBatch();
                }
              }
              processedCount++;
              onProgress?.call(processedCount, totalCount);
            case _IndexingDone():
              activeWorkers--;
              if (activeWorkers == 0) {
                await flushBatch();
                finish(const Ok(null));
              }
              receivePort.close();
            case _IndexingFailed(:final message):
              finish(Err(UnexpectedFailure(message)));
              receivePort.close();
          }
        } catch (e) {
          finish(Err(UnexpectedFailure('Database error during indexing: $e')));
        }
      });

      await Isolate.spawn(
        _workerIsolateEntry,
        _WorkerArgs(
          files: chunk,
          coverArtCacheDirectory: _coverArtCacheDirectory,
          sendPort: receivePort.sendPort,
          extractCover: false,
        ),
      );
    }

    if (activeWorkers == 0) {
      finish(const Ok(null));
    }

    return await completer.future;
  }

  @override
  Future<Result<void, Failure>> refreshFallbackMetadata({
    void Function(int current, int total)? onProgress,
  }) async {
    if (_isScanning) {
      return const Err(
          ValidationFailure('A scan is already in progress. Please wait.'));
    }
    _isScanning = true;
    final startEpoch = _restoreCancelEpoch;

    final List<SongRow> candidates;
    try {
      candidates = await (_db.select(_db.songs)
            ..where((t) =>
                t.isMissing.equals(false) &
                (t.trackArtistId.equals(_fallbackArtistName) |
                    (t.albumId.isNull() & t.hasNoCover.equals(false)))))
          .get();
    } catch (e) {
      // Defensive: if the SELECT itself fails, we must not leave
      // `_isScanning` stuck on — the instance would be permanently
      // unusable for subsequent scans. Return a typed failure instead,
      // and let the caller's marker-file logic retry on next launch.
      _isScanning = false;
      return Err(UnexpectedFailure(
          'Failed to query fallback metadata candidates.',
          cause: e));
    }

    if (_restoreCancelEpoch != startEpoch) {
      _isScanning = false;
      return const Err(
        ValidationFailure('Metadata recovery cancelled for backup restore.'),
      );
    }

    if (candidates.isEmpty) {
      _isScanning = false;
      return const Ok(null);
    }

    final files = candidates.map((r) => (r.filePath, r.format)).toList();
    return _reparseAndUpsert(
      files,
      onProgress: onProgress,
      profile: _ScanProfile(),
      pass: 't9_recovery',
      cancelEpoch: startEpoch,
    );
  }

  Future<void> _startBackgroundCoverExtraction() async {
    if (_isExtractingCovers) {
      return;
    }
    _isExtractingCovers = true;
    final startEpoch = _restoreCancelEpoch;
    final wallWatch = Stopwatch()..start();
    final coverProfile = _ScanProfile();

    final List<SongRow> songsWithoutCover;
    try {
      songsWithoutCover = await (_db.select(_db.songs)
            ..where(
                (t) => t.coverArtPath.isNull() & t.hasNoCover.equals(false)))
          .get();
    } catch (e) {
      _isExtractingCovers = false;
      debugPrint('Failed to query songs without cover: $e');
      wallWatch.stop();
      coverProfile.log(
        'covers',
        wallMilliseconds: wallWatch.elapsedMilliseconds,
        workers: 0,
      );
      return;
    }

    if (_restoreCancelEpoch != startEpoch || songsWithoutCover.isEmpty) {
      _isExtractingCovers = false;
      wallWatch.stop();
      coverProfile.log(
        'covers',
        wallMilliseconds: wallWatch.elapsedMilliseconds,
        workers: 0,
      );
      return;
    }

    final workerCount = math.min(Platform.numberOfProcessors, 2);
    final effectiveWorkerCount =
        math.min(workerCount, songsWithoutCover.length).toInt();
    final chunkSize = (songsWithoutCover.length / workerCount).ceil();
    final spawner = _coverWorkerSpawner ?? _defaultCoverWorkerSpawner;

    int activeWorkers = workerCount;
    final pendingUpdates = <String, _CoverUpdate>{};
    final ports = <ReceivePort>[];
    Timer? flushTimer;
    Future<void> flushChain = Future<void>.value();
    bool thresholdFlushPending = false;
    bool isFinalizing = false;
    final extractionCompleter = Completer<void>();

    late final Future<void> Function({required bool isFinal}) enqueueFlush;
    late final VoidCallback cancelCallback;

    void scheduleTimerIfNeeded() {
      if (isFinalizing ||
          pendingUpdates.isEmpty ||
          flushTimer != null ||
          _restoreCancelEpoch != startEpoch) {
        return;
      }
      flushTimer = Timer(_coverFlushInterval, () {
        flushTimer = null;
        unawaited(enqueueFlush(isFinal: false));
      });
    }

    Future<void> runSingleFlush({required bool isFinal}) async {
      if (pendingUpdates.isEmpty || _restoreCancelEpoch != startEpoch) {
        pendingUpdates.clear();
        return;
      }

      flushTimer?.cancel();
      flushTimer = null;
      final batch = Map<String, _CoverUpdate>.of(pendingUpdates);
      pendingUpdates.clear();
      thresholdFlushPending = false;

      final flushWatch = Stopwatch()..start();
      try {
        await _trackDbWrite(() {
          return _db.transaction(() async {
            for (final entry in batch.entries) {
              await (_db.update(_db.songs)
                    ..where((t) => t.filePath.equals(entry.key)))
                  .write(
                SongsCompanion(
                  coverArtPath: Value(entry.value.coverArtPath),
                  hasNoCover: Value(entry.value.hasNoCover),
                ),
              );
            }
          });
        });
      } catch (e) {
        debugPrint('Failed to flush cover art batch: $e');
        if (!isFinal && _restoreCancelEpoch == startEpoch) {
          for (final entry in batch.entries) {
            pendingUpdates.putIfAbsent(entry.key, () => entry.value);
          }
        }
      } finally {
        flushWatch.stop();
        coverProfile.add(
          'flushBatch',
          elapsedMicroseconds: flushWatch.elapsedMicroseconds,
          calls: 1,
          filesProcessed: batch.length,
        );
      }
    }

    enqueueFlush = ({required bool isFinal}) {
      flushChain = flushChain.then((_) async {
        await runSingleFlush(isFinal: isFinal);
        if (!isFinal) {
          scheduleTimerIfNeeded();
        }
      });
      return flushChain;
    };

    Future<void> finalize() async {
      if (isFinalizing) {
        return;
      }
      isFinalizing = true;
      flushTimer?.cancel();
      flushTimer = null;
      _activeCancelCallbacks.remove(cancelCallback);
      try {
        if (_restoreCancelEpoch == startEpoch) {
          await enqueueFlush(isFinal: true);
        }
      } finally {
        for (final port in ports) {
          port.close();
        }
        wallWatch.stop();
        coverProfile.log(
          'covers',
          wallMilliseconds: wallWatch.elapsedMilliseconds,
          workers: effectiveWorkerCount,
        );
        _isExtractingCovers = false;
        if (!extractionCompleter.isCompleted) {
          extractionCompleter.complete();
        }
      }
    }

    cancelCallback = () {
      _activeCancelCallbacks.remove(cancelCallback);
      isFinalizing = true;
      flushTimer?.cancel();
      flushTimer = null;
      pendingUpdates.clear();
      for (final port in ports) {
        port.close();
      }
      _isExtractingCovers = false;
      if (!extractionCompleter.isCompleted) {
        extractionCompleter.complete();
      }
    };
    _activeCancelCallbacks.add(cancelCallback);

    for (var i = 0; i < workerCount; i++) {
      final start = i * chunkSize;
      if (start >= songsWithoutCover.length) {
        activeWorkers--;
        continue;
      }
      final end = math.min(start + chunkSize, songsWithoutCover.length);
      final chunk = songsWithoutCover.sublist(start, end);

      final files = chunk.map((r) => (r.filePath, r.format)).toList();
      final receivePort = ReceivePort();
      ports.add(receivePort);

      receivePort.listen((message) async {
        if (_restoreCancelEpoch != startEpoch) {
          cancelCallback();
          return;
        }
        if (message is _IndexingProfile) {
          coverProfile.addWorkerProfile(message);
        } else if (message is Map<String, dynamic>) {
          final filePath = message['filePath'] as String?;
          final path = message['path'] as String?;
          final hasNoCover = message['hasNoCover'] as bool? ?? false;

          if (filePath != null) {
            pendingUpdates[filePath] =
                (coverArtPath: path, hasNoCover: hasNoCover);
            if (pendingUpdates.length >= _coverBatchSize &&
                !thresholdFlushPending) {
              thresholdFlushPending = true;
              flushTimer?.cancel();
              flushTimer = null;
              unawaited(enqueueFlush(isFinal: false));
            } else {
              scheduleTimerIfNeeded();
            }
          }
        } else if (message == 'DONE') {
          receivePort.close();
          activeWorkers--;
          if (activeWorkers == 0) {
            await finalize();
          }
        }
      });

      try {
        await spawner(files, _coverArtCacheDirectory, receivePort.sendPort);
      } catch (e) {
        debugPrint('Failed to spawn cover worker: $e');
        receivePort.close();
        activeWorkers--;
      }
    }

    if (activeWorkers == 0 && _isExtractingCovers) {
      await finalize();
    }

    await extractionCompleter.future;
  }

  @override
  Future<Result<List<Song>, Failure>> getAllSongs({
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async {
    try {
      final query = _db.select(_db.songs)
        ..orderBy([_buildOrderClause(sortOption, isAscending)]);
      return _mapRows(await query.get());
    } catch (e) {
      return Err(UnexpectedFailure('Failed to fetch all songs.', cause: e));
    }
  }

  @override
  Future<Result<Song, Failure>> getSongById(SongId id) async {
    try {
      final row = await (_db.select(_db.songs)
            ..where((t) => t.id.equals(id.value)))
          .getSingleOrNull();
      if (row == null) {
        return Err(NotFoundFailure('No song found with id "${id.value}".'));
      }
      return _mapper.toEntity(row);
    } catch (e) {
      return Err(
          UnexpectedFailure('Failed to fetch song "${id.value}".', cause: e));
    }
  }

  @override
  Future<Result<List<Song>, Failure>> searchSongs(
    String query, {
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async {
    final terms = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();

    if (terms.isEmpty) return const Ok([]);

    final ftsQuery = terms.map((t) => '"${_escapeFts5Term(t)}"*').join(' ');

    final orderColumn = switch (sortOption) {
      SongSortOption.title => 'LOWER(s.title)',
      SongSortOption.artist => 'LOWER(s.track_artist_id)',
      SongSortOption.album => 'LOWER(s.album_id)',
      SongSortOption.year => 's.year',
      SongSortOption.duration => 's.duration_ms',
      SongSortOption.dateAdded => 's.date_added_utc_ms',
    };
    final orderDir = isAscending ? 'ASC' : 'DESC';

    try {
      final rows = await _db
          .customSelect(
            'SELECT s.* FROM songs s '
            'JOIN songs_fts ON songs_fts.rowid = s.rowid '
            'WHERE songs_fts MATCH ? '
            'ORDER BY $orderColumn $orderDir '
            'LIMIT ?',
            variables: [
              Variable.withString(ftsQuery),
              Variable.withInt(_maxSearchResults),
            ],
            readsFrom: {_db.songs},
          )
          .map((row) => _db.songs.map(row.data))
          .get();

      return _mapRows(rows);
    } catch (e) {
      return Err(UnexpectedFailure('Failed to search songs.', cause: e));
    }
  }

  @override
  Future<Result<List<String>, Failure>> searchArtists(String query) async {
    final terms = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();

    if (terms.isEmpty) return const Ok([]);
    final ftsQuery = terms.map((t) => '"${_escapeFts5Term(t)}"*').join(' ');

    try {
      final rows = await _db.customSelect(
        'SELECT DISTINCT s.track_artist_id FROM songs s '
        'JOIN songs_fts ON songs_fts.rowid = s.rowid '
        'WHERE songs_fts MATCH ? '
        'LIMIT 10',
        variables: [Variable.withString(ftsQuery)],
        readsFrom: {_db.songs},
      ).get();

      return Ok(rows.map((r) => r.read<String>('track_artist_id')).toList());
    } catch (e) {
      return Err(UnexpectedFailure('Failed to search artists.', cause: e));
    }
  }

  @override
  Future<Result<List<String>, Failure>> searchAlbums(String query) async {
    final terms = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();

    if (terms.isEmpty) return const Ok([]);
    final ftsQuery = terms.map((t) => '"${_escapeFts5Term(t)}"*').join(' ');

    try {
      final rows = await _db.customSelect(
        'SELECT DISTINCT s.album_id FROM songs s '
        'JOIN songs_fts ON songs_fts.rowid = s.rowid '
        'WHERE songs_fts MATCH ? AND s.album_id IS NOT NULL '
        'LIMIT 10',
        variables: [Variable.withString(ftsQuery)],
        readsFrom: {_db.songs},
      ).get();

      return Ok(rows.map((r) => r.read<String>('album_id')).toList());
    } catch (e) {
      return Err(UnexpectedFailure('Failed to search albums.', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> updateLyricOffset(
    SongId id,
    int offsetMs,
  ) async {
    try {
      await (_db.update(_db.songs)..where((t) => t.id.equals(id.value)))
          .write(SongsCompanion(lyricOffsetMs: Value(offsetMs)));
      return const Ok(null);
    } catch (e) {
      return Err(
        UnexpectedFailure('Failed to update lyric offset.', cause: e),
      );
    }
  }

  // --- Reactive Streams (Drift .watch) ---

  @override
  Stream<Result<List<Song>, Failure>> watchSongsWindow({
    required int offset,
    required int limit,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
    String query = '',
  }) {
    // No `.distinct()` here on purpose. See Sprint9_P0_T2.md §2.3:
    // deduplication via `Song.==` (which compares only by id) would silence
    // content changes (coverArtPath, title, isMissing, ...) on songs already
    // present in the window — exactly the ghost-cover bug T1+T2 close.
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      final q = _db.select(_db.songs)
        ..orderBy([_buildOrderClause(sortOption, isAscending)])
        ..limit(limit, offset: offset);

      return q.watch().map((rows) {
        try {
          return _mapRows(rows);
        } catch (e) {
          return Err(
              UnexpectedFailure('Failed to watch songs window.', cause: e));
        }
      });
    }

    final terms = trimmed
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();

    if (terms.isEmpty) {
      return Stream.value(const Ok(<Song>[]));
    }

    final ftsQuery = terms.map((t) => '"${_escapeFts5Term(t)}"*').join(' ');

    final orderColumn = switch (sortOption) {
      SongSortOption.title => 'LOWER(s.title)',
      SongSortOption.artist => 'LOWER(s.track_artist_id)',
      SongSortOption.album => 'LOWER(s.album_id)',
      SongSortOption.year => 's.year',
      SongSortOption.duration => 's.duration_ms',
      SongSortOption.dateAdded => 's.date_added_utc_ms',
    };
    final orderDir = isAscending ? 'ASC' : 'DESC';

    return _db
        .customSelect(
          'SELECT s.* FROM songs s '
          'JOIN songs_fts ON songs_fts.rowid = s.rowid '
          'WHERE songs_fts MATCH ? '
          'ORDER BY $orderColumn $orderDir '
          'LIMIT ? OFFSET ?',
          variables: [
            Variable.withString(ftsQuery),
            Variable.withInt(limit),
            Variable.withInt(offset),
          ],
          readsFrom: {_db.songs},
        )
        .watch()
        .map((rows) {
          try {
            return _mapRows(
                rows.map((row) => _db.songs.map(row.data)).toList());
          } catch (e) {
            return Err(
                UnexpectedFailure('Failed to watch songs window.', cause: e));
          }
        });
  }

  @override
  Stream<Result<int, Failure>> watchSongsCount({String query = ''}) {
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      return _db
          .customSelect(
            'SELECT COUNT(*) AS n FROM songs',
            readsFrom: {_db.songs},
          )
          .watch()
          .map((rows) => Ok(rows.first.data['n'] as int));
    }

    final terms = trimmed
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();

    if (terms.isEmpty) {
      return Stream.value(const Ok(0));
    }

    final ftsQuery = terms.map((t) => '"${_escapeFts5Term(t)}"*').join(' ');

    // readsFrom: {_db.songs} is REQUIRED — see Sprint9_P0_T2.md §2.6.
    // The SQL only names `songs_fts`, a virtual FTS5 external-content table
    // whose content is maintained by triggers on `songs`. Declaring `songs`
    // explicitly anchors reactivity to the physical table that the scanner
    // and cover extraction actually write to.
    return _db
        .customSelect(
          'SELECT COUNT(*) AS n FROM songs_fts WHERE songs_fts MATCH ?',
          variables: [Variable.withString(ftsQuery)],
          readsFrom: {_db.songs},
        )
        .watch()
        .map((rows) => Ok(rows.first.data['n'] as int));
  }

  @override
  Stream<Result<List<(String, int)>, Failure>> watchAlphabeticalIndex({
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
    String query = '',
  }) {
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      return (_db.selectOnly(_db.songs)
            ..addColumns([_db.songs.sectionKey, _db.songs.sectionKey.count()])
            ..groupBy([_db.songs.sectionKey])
            ..orderBy([OrderingTerm.asc(_db.songs.sectionKey)]))
          .watch()
          .map((counts) {
        try {
          var running = 0;
          final result = <(String, int)>[];
          for (final row in counts) {
            final letter = row.read(_db.songs.sectionKey)!;
            result.add((letter, running));
            running += row.read(_db.songs.sectionKey.count())!;
          }
          return Ok(result);
        } catch (e) {
          return Err(UnexpectedFailure('Failed to watch alphabetical index.',
              cause: e));
        }
      });
    }

    final terms = trimmed
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();

    if (terms.isEmpty) {
      return Stream.value(const Ok(<(String, int)>[]));
    }

    final ftsQuery = terms.map((t) => '"${_escapeFts5Term(t)}"*').join(' ');

    return _db
        .customSelect(
          'SELECT s.section_key AS section_key, COUNT(*) AS n '
          'FROM songs s '
          'JOIN songs_fts ON songs_fts.rowid = s.rowid '
          'WHERE songs_fts MATCH ? '
          'GROUP BY s.section_key '
          'ORDER BY s.section_key',
          variables: [Variable.withString(ftsQuery)],
          readsFrom: {_db.songs},
        )
        .watch()
        .map((rows) {
          try {
            var running = 0;
            final result = <(String, int)>[];
            for (final row in rows) {
              final letter = row.data['section_key'] as String;
              result.add((letter, running));
              running += row.data['n'] as int;
            }
            return Ok(result);
          } catch (e) {
            return Err(UnexpectedFailure('Failed to watch alphabetical index.',
                cause: e));
          }
        });
  }

  @override
  Stream<Result<List<Album>, Failure>> watchAllAlbums({
    AlbumSortOption sortOption = AlbumSortOption.name,
    bool isAscending = true,
  }) {
    final orderCol = switch (sortOption) {
      AlbumSortOption.name => 'LOWER(album_id)',
      AlbumSortOption.artist => 'LOWER(artist)',
      AlbumSortOption.songCount => 'song_count',
    };
    final orderDir = isAscending ? 'ASC' : 'DESC';

    return _db
        .customSelect(
          'SELECT album_id, COALESCE(album_artist_id, track_artist_id) AS artist, '
          'MAX(cover_art_path) AS cover_art_path, COUNT(*) AS song_count '
          'FROM songs WHERE album_id IS NOT NULL '
          'GROUP BY album_id ORDER BY $orderCol $orderDir',
          readsFrom: {_db.songs},
        )
        .watch()
        .map((rows) {
          try {
            final albums = rows
                .map((r) => Album(
                      id: r.read<String>('album_id'),
                      name: r.read<String>('album_id'),
                      artist: r.read<String>('artist'),
                      songCount: r.read<int>('song_count'),
                      coverArtPath: r.read<String?>('cover_art_path'),
                    ))
                .toList();
            return Ok(albums);
          } catch (e) {
            return Err(UnexpectedFailure('Failed to watch albums.', cause: e));
          }
        });
  }

  @override
  Stream<Result<List<Artist>, Failure>> watchAllArtists({
    ArtistSortOption sortOption = ArtistSortOption.name,
    bool isAscending = true,
  }) {
    return _db
        .customSelect(
          'SELECT track_artist_id, album_id, cover_art_path FROM songs',
          readsFrom: {_db.songs},
        )
        .watch()
        .asyncMap((rows) async {
          try {
            final data = rows
                .map((r) => (
                      r.read<String>('track_artist_id'),
                      r.read<String?>('album_id'),
                      r.read<String?>('cover_art_path'),
                    ))
                .toList();

            final artists = await Isolate.run(() => _computeArtists((
                  data: data,
                  sortOption: sortOption,
                  isAscending: isAscending,
                )));

            return Ok(artists);
          } catch (e) {
            return Err(UnexpectedFailure('Failed to watch artists.', cause: e));
          }
        });
  }

  @override
  Stream<Result<List<Genre>, Failure>> watchAllGenres() {
    return _db
        .customSelect(
          'SELECT genre_names FROM songs',
          readsFrom: {_db.songs},
        )
        .watch()
        .asyncMap((rows) async {
          try {
            final data =
                rows.map((r) => r.read<String>('genre_names')).toList();
            final genres = await Isolate.run(() => _computeGenres(data));
            return Ok(genres);
          } catch (e) {
            return Err(UnexpectedFailure('Failed to watch genres.', cause: e));
          }
        });
  }

  @override
  Stream<Result<List<FolderSummary>, Failure>> watchAllFolders() {
    return _db
        .customSelect(
          'SELECT file_path FROM songs',
          readsFrom: {_db.songs},
        )
        .watch()
        .asyncMap((rows) async {
          try {
            final data = rows.map((r) => r.read<String>('file_path')).toList();
            final folders = await Isolate.run(() => _computeFolders(data));
            return Ok(folders);
          } catch (e) {
            return Err(UnexpectedFailure('Failed to watch folders.', cause: e));
          }
        });
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByArtist(ArtistId artistId) {
    final query = _db.select(_db.songs)
      ..where((t) => t.trackArtistId.equals(artistId.value));
    return query.watch().map((rows) => _mapRows(rows));
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByAlbum(AlbumId albumId) {
    final query = _db.select(_db.songs)
      ..where((t) => t.albumId.equals(albumId.value));
    return query.watch().map((rows) => _mapRows(rows));
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByFolder(String folderPath) {
    final likePattern = '${_escapeLikePattern(folderPath)}%';
    return _db
        .customSelect(
          "SELECT * FROM songs WHERE file_path LIKE ? ESCAPE '\\' ORDER BY file_path",
          variables: [Variable.withString(likePattern)],
          readsFrom: {_db.songs},
        )
        .watch()
        .map((rows) =>
            _mapRows(rows.map((row) => _db.songs.map(row.data)).toList()));
  }

  // --- Helpers ---

  OrderingTerm Function($SongsTable) _buildOrderClause(
      SongSortOption option, bool isAscending) {
    final mode = isAscending ? OrderingMode.asc : OrderingMode.desc;
    return (t) {
      switch (option) {
        case SongSortOption.title:
          return OrderingTerm(expression: t.title.lower(), mode: mode);
        case SongSortOption.artist:
          return OrderingTerm(expression: t.trackArtistId.lower(), mode: mode);
        case SongSortOption.album:
          return OrderingTerm(expression: t.albumId.lower(), mode: mode);
        case SongSortOption.year:
          return OrderingTerm(expression: t.year, mode: mode);
        case SongSortOption.duration:
          return OrderingTerm(expression: t.durationMs, mode: mode);
        case SongSortOption.dateAdded:
          return OrderingTerm(expression: t.dateAddedUtcMs, mode: mode);
      }
    };
  }

  String _escapeFts5Term(String term) => term.replaceAll('"', '""');

  String _escapeLikePattern(String input) {
    return input
        .replaceAll('\\', '\\\\')
        .replaceAll('%', '\\%')
        .replaceAll('_', '\\_');
  }

  Result<List<Song>, Failure> _mapRows(List<SongRow> rows) {
    final songs = <Song>[];
    for (final row in rows) {
      final result = _mapper.toEntity(row);
      if (result.isErr) {
        return result.when(ok: (_) => const Ok([]), err: Err.new);
      }
      songs.add(result.valueOrNull!);
    }
    return Ok(songs);
  }
}

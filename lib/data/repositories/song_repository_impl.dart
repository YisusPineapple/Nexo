import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;

import '../../core/error/failures.dart';
import '../../core/utils/artist_splitter.dart';
import '../../core/utils/crash_logger.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/app_preferences.dart';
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

/// Content-addressed cache key for a cover image (SHA-256 over raw image bytes).
String computeCoverId(Uint8List coverBytes) {
  return sha256.convert(coverBytes).toString();
}

const _fallbackArtistName = 'Unknown Artist';

/// Per-file input passed to scan worker isolates.
typedef ScanWorkerFileInput = ({
  String path,
  AudioFormat format,
  int? existingFileSizeBytes,
  int? existingFileModifiedUtcMs,
  bool needsCoverIfSameSize,
  bool skipUnchanged,
});

/// Seam for spawning scan workers during `_reparseAndUpsert`.
@visibleForTesting
typedef ScanWorkerSpawner = Future<void> Function(
  List<ScanWorkerFileInput> files,
  String coverArtCacheDirectory,
  SendPort sendPort,
);

/// Seam for capturing structured scan log events without mutating global
/// `CrashLogger` state in tests.
@visibleForTesting
typedef ScanLogEventCallback = void Function(
  String category,
  String message,
);

typedef _PendingUpsert = ({Song song, bool updateCover});

sealed class _IndexingMessage {
  const _IndexingMessage();
}

final class _IndexingProgress extends _IndexingMessage {
  const _IndexingProgress(
    this.current,
    this.total,
    this.song, {
    this.updateCover = false,
  });

  final int current;
  final int total;
  final Song? song;
  final bool updateCover;
}

final class _IndexingProfile extends _IndexingMessage {
  const _IndexingProfile({
    required this.readAllMetadataMicroseconds,
    required this.readAllMetadataCalls,
    required this.cacheCoverArtMicroseconds,
    required this.cacheCoverArtCalls,
  });

  final int readAllMetadataMicroseconds;
  final int readAllMetadataCalls;
  final int cacheCoverArtMicroseconds;
  final int cacheCoverArtCalls;
}

final class _IndexingFailureSummary extends _IndexingMessage {
  const _IndexingFailureSummary({
    required this.failedCount,
    required this.errorBreakdown,
  });

  final int failedCount;
  final Map<String, int> errorBreakdown;
}

final class _IndexingDone extends _IndexingMessage {
  const _IndexingDone();
}

final class _IndexingFailed extends _IndexingMessage {
  const _IndexingFailed(this.message);
  final String message;
}

sealed class _BuildSongResult {
  const _BuildSongResult();
}

final class _BuildSongSkipped extends _BuildSongResult {
  const _BuildSongSkipped();
}

final class _BuildSongSucceeded extends _BuildSongResult {
  const _BuildSongSucceeded({
    required this.song,
    required this.updateCover,
  });

  final Song song;
  final bool updateCover;
}

final class _BuildSongFailed extends _BuildSongResult {
  const _BuildSongFailed(this.errorKey);

  final String errorKey;
}

class _WorkerTimingAccumulator {
  int readAllMetadataMicroseconds = 0;
  int readAllMetadataCalls = 0;
  int cacheCoverArtMicroseconds = 0;
  int cacheCoverArtCalls = 0;

  void record(String phase, int elapsedMicroseconds) {
    switch (phase) {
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
      readAllMetadataMicroseconds: readAllMetadataMicroseconds,
      readAllMetadataCalls: readAllMetadataCalls,
      cacheCoverArtMicroseconds: cacheCoverArtMicroseconds,
      cacheCoverArtCalls: cacheCoverArtCalls,
    );
  }
}

class _WorkerFailureAccumulator {
  int failedCount = 0;
  final Map<String, int> errorBreakdown = <String, int>{};

  void record(String errorKey) {
    failedCount++;
    errorBreakdown[errorKey] = (errorBreakdown[errorKey] ?? 0) + 1;
  }

  _IndexingFailureSummary snapshot() {
    return _IndexingFailureSummary(
      failedCount: failedCount,
      errorBreakdown: Map<String, int>.from(errorBreakdown),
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
    required ScanLogEventCallback logEvent,
  }) {
    for (final phase in phases) {
      final totals = _totals[phase]!;
      logEvent(
        'scan_profile',
        'pasada=$pass fase=$phase '
            'ms_acumulados=${(totals.microseconds / 1000).toStringAsFixed(3)} '
            'llamadas=${totals.calls} '
            'archivos_procesados=${totals.filesProcessed}',
      );
    }
    logEvent(
      'scan_profile',
      'pasada=$pass fase=total '
          'wall_ms=$wallMilliseconds workers=$workers',
    );
  }
}

class _ScanFailureTotals {
  int failedCount = 0;
  final Map<String, int> errorBreakdown = <String, int>{};

  void add(_IndexingFailureSummary summary) {
    failedCount += summary.failedCount;
    summary.errorBreakdown.forEach((key, count) {
      errorBreakdown[key] = (errorBreakdown[key] ?? 0) + count;
    });
  }

  void log(
    String pass, {
    required ScanLogEventCallback logEvent,
  }) {
    if (failedCount == 0) {
      return;
    }
    final sortedEntries = errorBreakdown.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final breakdown = sortedEntries.map((e) => '${e.key}=${e.value}').join(',');
    logEvent(
      'scan_errors',
      'pass=$pass failed_files=$failedCount breakdown=$breakdown',
    );
  }
}

class _WorkerArgs {
  const _WorkerArgs({
    required this.files,
    required this.coverArtCacheDirectory,
    required this.sendPort,
  });

  final List<ScanWorkerFileInput> files;
  final String coverArtCacheDirectory;
  final SendPort sendPort;
}

String _describeSafeError(Object error, AudioFormat format) {
  if (error is FileSystemException) {
    final errorCode = error.osError?.errorCode;
    if (errorCode != null) {
      return '${error.runtimeType}(errno=$errorCode):${format.name}';
    }
  }
  return '${error.runtimeType}:${format.name}';
}

String _computeSectionKey(String raw) {
  if (raw.isEmpty) {
    return '#';
  }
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
  final workerFailures = _WorkerFailureAccumulator();
  AudioFormat? activeFormat;
  final metadataReader = MetadataDatasource(
    onTiming: workerTiming.record,
    onError: (phase, error) {
      final currentFormat = activeFormat;
      if (phase == 'amr.readAllMetadata' && currentFormat != null) {
        workerFailures.record(_describeSafeError(error, currentFormat));
      }
    },
  );
  late final _IndexingMessage completionMessage;

  try {
    for (final item in args.files) {
      Song? song;
      bool updateCover = false;
      activeFormat = item.format;
      try {
        final result = await _buildSong(
          item.path,
          item.format,
          metadataReader: metadataReader,
          coverArtCacheDirectory: args.coverArtCacheDirectory,
          existingFileSizeBytes: item.existingFileSizeBytes,
          existingFileModifiedUtcMs: item.existingFileModifiedUtcMs,
          needsCoverIfSameSize: item.needsCoverIfSameSize,
          skipUnchanged: item.skipUnchanged,
          onNonFatalError: (error, format) {
            workerFailures.record(_describeSafeError(error, format));
          },
        );
        switch (result) {
          case _BuildSongSkipped():
            break;
          case _BuildSongSucceeded(
              song: final builtSong,
              updateCover: final builtUpdateCover,
            ):
            song = builtSong;
            updateCover = builtUpdateCover;
          case _BuildSongFailed(:final errorKey):
            workerFailures.record(errorKey);
        }
      } catch (e) {
        workerFailures.record(_describeSafeError(e, item.format));
      } finally {
        activeFormat = null;
      }

      args.sendPort.send(_IndexingProgress(
        0,
        0,
        song,
        updateCover: updateCover,
      ));
      await Future.delayed(const Duration(milliseconds: 10));
    }
    completionMessage = const _IndexingDone();
  } catch (e) {
    completionMessage = _IndexingFailed(
      'Scan worker failed (${e.runtimeType}).',
    );
  }

  args.sendPort.send(workerTiming.snapshot());
  if (workerFailures.failedCount > 0) {
    args.sendPort.send(workerFailures.snapshot());
  }
  args.sendPort.send(completionMessage);
}

Future<_BuildSongResult> _buildSong(
  String path,
  AudioFormat format, {
  required MetadataDatasource metadataReader,
  required String coverArtCacheDirectory,
  required int? existingFileSizeBytes,
  required int? existingFileModifiedUtcMs,
  required bool needsCoverIfSameSize,
  required bool skipUnchanged,
  void Function(Object error, AudioFormat format)? onNonFatalError,
}) async {
  final file = File(path);
  final stat = await file.stat();
  if (stat.type == FileSystemEntityType.notFound) {
    return _BuildSongFailed('FileNotFound:${format.name}');
  }
  if (stat.type != FileSystemEntityType.file) {
    return _BuildSongFailed('NotAFile:${format.name}');
  }
  final DateTime modifiedUtc = stat.modified.toUtc();
  final int fileModifiedUtcMs = modifiedUtc.millisecondsSinceEpoch;

  final bool isUnchanged = existingFileSizeBytes != null &&
      existingFileSizeBytes == stat.size &&
      existingFileModifiedUtcMs != null &&
      existingFileModifiedUtcMs > 0 &&
      existingFileModifiedUtcMs == fileModifiedUtcMs;

  if (skipUnchanged && isUnchanged && !needsCoverIfSameSize) {
    return const _BuildSongSkipped();
  }

  final bool extractCover = existingFileSizeBytes == null ||
      existingFileSizeBytes != stat.size ||
      needsCoverIfSameSize;

  const placeholderId = SongId(0);

  String title = p.basenameWithoutExtension(path);
  String artist = _fallbackArtistName;
  String? albumArtist;
  String? album;
  int? trackNumber;
  int? trackTotal;
  int? discNumber;
  int? discTotal;
  Duration duration = Duration.zero;
  List<String> genres = const [];
  int? year;
  String? coverArtPath;
  bool hasNoCover = false;
  double? replayGainTrackDb;
  double? replayGainAlbumDb;
  String? composer;
  String? publisher;
  String? copyright;
  String? isrc;
  String? upc;
  String? comment;
  bool? isExplicit;

  try {
    final extracted = await metadataReader.read(
      file,
      extractCover: extractCover,
      readReplayGain: true,
      format: format,
    );
    title = extracted.title ?? title;
    artist = extracted.artist ?? artist;
    albumArtist = extracted.albumArtist;
    album = extracted.album;
    trackNumber = extracted.trackNumber;
    trackTotal = extracted.trackTotal;
    discNumber = extracted.discNumber;
    discTotal = extracted.discTotal;
    duration = extracted.duration;
    genres = extracted.genres;
    year = extracted.year;
    composer = extracted.composer;
    publisher = extracted.publisher;
    copyright = extracted.copyright;
    isrc = extracted.isrc;
    upc = extracted.upc;
    comment = extracted.comment;
    isExplicit = extracted.isExplicit;

    hasNoCover = extractCover && extracted.coverArtBytes == null;

    replayGainTrackDb = extracted.replayGainTrackDb;
    replayGainAlbumDb = extracted.replayGainAlbumDb;

    if (extractCover && extracted.coverArtBytes != null) {
      coverArtPath = await metadataReader.cacheCoverArt(
        coverBytes: extracted.coverArtBytes!,
        cacheDirectory: coverArtCacheDirectory,
        coverId: computeCoverId(extracted.coverArtBytes!),
      );
    }
  } catch (e) {
    onNonFatalError?.call(e, format);
    debugPrint('Metadata read failed (${_describeSafeError(e, format)}).');
  }

  final songResult = Song.create(
    id: placeholderId,
    title: title,
    trackArtistId: ArtistId(artist),
    albumArtistId: albumArtist == null ? null : ArtistId(albumArtist),
    albumId: album == null ? null : AlbumId(album),
    trackNumber: trackNumber,
    trackTotal: trackTotal,
    discNumber: discNumber,
    discTotal: discTotal,
    duration: duration,
    filePath: path,
    format: format,
    fileSizeBytes: stat.size,
    fileModifiedUtc: modifiedUtc,
    genreNames: genres,
    year: year,
    coverArtPath: coverArtPath,
    replayGainTrackDb: replayGainTrackDb,
    replayGainAlbumDb: replayGainAlbumDb,
    dateAddedUtc: DateTime.now().toUtc(),
    hasNoCover: hasNoCover,
    sectionKey: _computeSectionKey(title),
    composer: composer,
    publisher: publisher,
    copyright: copyright,
    isrc: isrc,
    upc: upc,
    comment: comment,
    isExplicit: isExplicit,
  );

  return switch (songResult) {
    Ok(value: final song) =>
      _BuildSongSucceeded(song: song, updateCover: extractCover),
    Err(error: final failure) => _BuildSongFailed(
        'SongValidation(${failure.runtimeType}):${format.name}',
      ),
  };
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
      if (key.isEmpty) {
        continue;
      }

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
      if (albumId != null && albumId.isNotEmpty) {
        entry.albums.add(albumId);
      }

      map[key] = (
        displayName: entry.displayName,
        songCount: entry.songCount + 1,
        albums: entry.albums,
        collabCount: entry.collabCount + (isCollab ? 1 : 0),
        coverArtPath: entry.coverArtPath ?? coverArtPath,
      );
    }
  }

  final list = map.values
      .map((e) => Artist(
            name: e.displayName,
            songCount: e.songCount,
            albumCount: e.albums.length,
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

bool _matchesMultiArtist(
  String rawTrackArtistId,
  String normalizedTarget,
  MultiArtistRole role,
) {
  final artists = splitArtists(rawTrackArtistId);
  if (artists.isEmpty) {
    return false;
  }
  return switch (role) {
    MultiArtistRole.all =>
      artists.any((a) => normalizeArtist(a) == normalizedTarget),
    MultiArtistRole.main => normalizeArtist(artists.first) == normalizedTarget,
    MultiArtistRole.collaboration => artists.length > 1 &&
        normalizeArtist(artists.first) != normalizedTarget &&
        artists.skip(1).any((a) => normalizeArtist(a) == normalizedTarget),
  };
}

/// Emits the initial DB snapshot immediately (`0 ms` UI latency) and coalesces
/// rapid subsequent bursts (such as 50-row batch flushes during library scans)
/// so expensive full-table isolate aggregations only re-run once per [window].
Stream<T> _coalesceStream<T>(
  Stream<T> source, {
  Duration window = const Duration(milliseconds: 350),
}) {
  late final StreamController<T> controller;
  StreamSubscription<T>? subscription;
  Timer? timer;
  var hasEmittedInitial = false;
  var hasPending = false;
  late T pendingValue;

  void flush() {
    timer?.cancel();
    timer = null;
    if (hasPending && !controller.isClosed) {
      hasPending = false;
      controller.add(pendingValue);
    }
  }

  controller = StreamController<T>(
    onListen: () {
      subscription = source.listen(
        (value) {
          if (!hasEmittedInitial) {
            hasEmittedInitial = true;
            controller.add(value);
            return;
          }
          pendingValue = value;
          hasPending = true;
          timer?.cancel();
          timer = Timer(window, flush);
        },
        onError: controller.addError,
        onDone: () {
          flush();
          unawaited(controller.close());
        },
      );
    },
    onCancel: () {
      timer?.cancel();
      timer = null;
      hasPending = false;
      return subscription?.cancel();
    },
  );

  return controller.stream;
}

Future<void> _defaultScanWorkerSpawner(
  List<ScanWorkerFileInput> files,
  String coverArtCacheDirectory,
  SendPort sendPort,
) async {
  await Isolate.spawn(
    _workerIsolateEntry,
    _WorkerArgs(
      files: files,
      coverArtCacheDirectory: coverArtCacheDirectory,
      sendPort: sendPort,
    ),
  );
}

class SongRepositoryImpl implements SongRepository {
  SongRepositoryImpl(
    this._db, {
    required String coverArtCacheDirectory,
    required LibraryFolderRepository libraryFolderRepository,
    SongMapper mapper = const SongMapper(),
    @visibleForTesting ScanWorkerSpawner? scanWorkerSpawner,
    @visibleForTesting ScanLogEventCallback? scanLogEvent,
  })  : _coverArtCacheDirectory = coverArtCacheDirectory,
        _libraryFolderRepository = libraryFolderRepository,
        _mapper = mapper,
        _scanWorkerSpawner = scanWorkerSpawner,
        _scanLogEvent = scanLogEvent ?? CrashLogger.logEvent;

  final AppDatabase _db;
  final String _coverArtCacheDirectory;
  final LibraryFolderRepository _libraryFolderRepository;
  final SongMapper _mapper;
  final ScanWorkerSpawner? _scanWorkerSpawner;
  final ScanLogEventCallback _scanLogEvent;

  PerformanceProfile _performanceProfile = PerformanceProfile.balanced;
  bool _isScanning = false;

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
  static const int _scanBatchSize = 50;

  @visibleForTesting
  bool get isScanningForTest => _isScanning;

  @override
  void setPerformanceProfile(PerformanceProfile profile) {
    _performanceProfile = profile;
  }

  int _resolveWorkerCount() {
    final int cpus = math.max(1, Platform.numberOfProcessors);
    if (_performanceProfile == PerformanceProfile.eco) {
      return 1;
    }
    if (Platform.isAndroid) {
      return math.min(cpus, 2);
    }
    return math.min(cpus, 4);
  }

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
    return _scanAndPersist(
      directoryPaths,
      onProgress: onProgress,
      skipUnchanged: true,
      markMissingOutsideScan: false,
    );
  }

  @override
  Future<Result<void, Failure>> refresh({
    void Function(int current, int total)? onProgress,
    bool forceFullRescan = false,
  }) async {
    final foldersResult = await _libraryFolderRepository.getIndexedFolders();
    final List<String> paths;
    switch (foldersResult) {
      case Err(error: final e):
        return Err(e);
      case Ok(value: final folders):
        paths = folders.map((f) => f.path).toList();
    }
    return _scanAndPersist(
      paths,
      onProgress: onProgress,
      skipUnchanged: !forceFullRescan,
      markMissingOutsideScan: true,
    );
  }

  Future<Result<void, Failure>> _scanAndPersist(
    List<String> directoryPaths, {
    void Function(int current, int total)? onProgress,
    required bool skipUnchanged,
    required bool markMissingOutsideScan,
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
      if (markMissingOutsideScan && _restoreCancelEpoch == startEpoch) {
        try {
          await _markMissingNotIn(const <String>{});
        } catch (e) {
          _isScanning = false;
          wallWatch.stop();
          return Err(
            UnexpectedFailure('Failed to mark missing songs: $e', cause: e),
          );
        }
      }
      _isScanning = false;
      wallWatch.stop();
      scanProfile.log(
        'scan',
        wallMilliseconds: wallWatch.elapsedMilliseconds,
        workers: 0,
        logEvent: _scanLogEvent,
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
      skipUnchanged: skipUnchanged,
      markMissingOutsideScan: markMissingOutsideScan,
    );
  }

  Future<Result<void, Failure>> _reparseAndUpsert(
    List<(String, AudioFormat)> allFiles, {
    void Function(int current, int total)? onProgress,
    required _ScanProfile profile,
    required String pass,
    Stopwatch? wallWatch,
    required int cancelEpoch,
    required bool skipUnchanged,
    bool markMissingOutsideScan = false,
  }) async {
    final passWallWatch = wallWatch ?? (Stopwatch()..start());

    final existingMeta = <String,
        ({
      int fileSizeBytes,
      int fileModifiedUtcMs,
      String? coverArtPath,
      bool hasNoCover,
      bool isMissing,
    })>{};

    try {
      final existingRows = await (_db.selectOnly(_db.songs)
            ..addColumns([
              _db.songs.filePath,
              _db.songs.fileSizeBytes,
              _db.songs.fileModifiedUtcMs,
              _db.songs.coverArtPath,
              _db.songs.hasNoCover,
              _db.songs.isMissing,
            ]))
          .get();
      for (final row in existingRows) {
        final path = row.read(_db.songs.filePath);
        final size = row.read(_db.songs.fileSizeBytes);
        if (path != null && size != null) {
          existingMeta[path] = (
            fileSizeBytes: size,
            fileModifiedUtcMs: row.read(_db.songs.fileModifiedUtcMs) ?? 0,
            coverArtPath: row.read(_db.songs.coverArtPath),
            hasNoCover: row.read(_db.songs.hasNoCover) ?? false,
            isMissing: row.read(_db.songs.isMissing) ?? false,
          );
        }
      }
    } catch (e) {
      _isScanning = false;
      passWallWatch.stop();
      return Err(
        UnexpectedFailure('Database error preparing index pass: $e', cause: e),
      );
    }

    if (_restoreCancelEpoch != cancelEpoch) {
      _isScanning = false;
      passWallWatch.stop();
      return const Err(
        ValidationFailure('Scan cancelled for backup restore.'),
      );
    }

    final workerInputs = <ScanWorkerFileInput>[
      for (final (path, format) in allFiles)
        (
          path: path,
          format: format,
          existingFileSizeBytes: existingMeta[path]?.fileSizeBytes,
          existingFileModifiedUtcMs: existingMeta[path]?.fileModifiedUtcMs,
          needsCoverIfSameSize: existingMeta[path] == null ||
              (existingMeta[path]!.coverArtPath == null &&
                  !existingMeta[path]!.hasNoCover),
          skipUnchanged:
              skipUnchanged && !(existingMeta[path]?.isMissing ?? false),
        ),
    ];

    final workerCount = _resolveWorkerCount();
    final chunkSize = (workerInputs.length / workerCount).ceil();
    final chunks = <List<ScanWorkerFileInput>>[];
    for (var i = 0; i < workerCount; i++) {
      final start = i * chunkSize;
      if (start >= workerInputs.length) {
        break;
      }
      final end = math.min(start + chunkSize, workerInputs.length);
      chunks.add(workerInputs.sublist(start, end));
    }

    final effectiveWorkerCount = chunks.length;
    final spawner = _scanWorkerSpawner ?? _defaultScanWorkerSpawner;

    final completer = Completer<Result<void, Failure>>();
    final batchSongs = <_PendingUpsert>[];
    final ports = <ReceivePort>[];
    final failureTotals = _ScanFailureTotals();
    int activeWorkers = effectiveWorkerCount;
    int processedCount = 0;
    final totalCount = workerInputs.length;
    Future<void> flushChain = Future<void>.value();
    bool thresholdFlushPending = false;

    Future<void> flushBatch({required bool drainAll}) async {
      try {
        while (batchSongs.isNotEmpty &&
            _restoreCancelEpoch == cancelEpoch &&
            (drainAll || batchSongs.length >= _scanBatchSize)) {
          final count = math.min(_scanBatchSize, batchSongs.length);
          final toInsert = batchSongs.sublist(0, count);
          batchSongs.removeRange(0, count);

          final flushWatch = Stopwatch()..start();
          try {
            await _trackDbWrite(() async {
              await _db.batch((batch) {
                for (final item in toInsert) {
                  final song = item.song;
                  batch.insert(
                    _db.songs,
                    _mapper.toCompanionForUpsert(song),
                    onConflict: DoUpdate(
                      (_) => _mapper.toScannerUpdateCompanion(
                        song,
                        updateCover: item.updateCover,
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
      } finally {
        thresholdFlushPending = false;
      }
    }

    Future<void> enqueueFlush({required bool drainAll}) {
      final next = flushChain
          .catchError((Object _) {})
          .then((_) => flushBatch(drainAll: drainAll));
      flushChain = next;
      return next;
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
          logEvent: _scanLogEvent,
        );
        failureTotals.log(pass, logEvent: _scanLogEvent);
        completer.complete(result);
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

    void handleProgressSong(Song? song, {required bool updateCover}) {
      if (song != null) {
        batchSongs.add((song: song, updateCover: updateCover));
        if (batchSongs.length >= _scanBatchSize && !thresholdFlushPending) {
          thresholdFlushPending = true;
          unawaited(
            enqueueFlush(drainAll: false).catchError((Object e) {
              finish(
                Err(UnexpectedFailure('Database error during indexing: $e')),
              );
            }),
          );
        }
      }
      processedCount++;
      onProgress?.call(processedCount, totalCount);
    }

    for (final chunk in chunks) {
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
            case final _IndexingFailureSummary failureSummary:
              failureTotals.add(failureSummary);
            case _IndexingProgress(:final song, :final updateCover):
              handleProgressSong(song, updateCover: updateCover);
            case final Song song:
              handleProgressSong(song, updateCover: true);
            case final ({Song song, bool updateCover}) entry:
              handleProgressSong(entry.song, updateCover: entry.updateCover);
            case _IndexingDone() || 'DONE':
              receivePort.close();
              activeWorkers--;
              if (activeWorkers == 0) {
                await enqueueFlush(drainAll: true);
                if (markMissingOutsideScan &&
                    _restoreCancelEpoch == cancelEpoch) {
                  await _markMissingNotIn(
                    allFiles.map((entry) => entry.$1).toSet(),
                  );
                }
                finish(const Ok(null));
              }
            case _IndexingFailed(:final message):
              receivePort.close();
              finish(Err(UnexpectedFailure(message)));
          }
        } catch (e) {
          finish(Err(UnexpectedFailure('Database error during indexing: $e')));
        }
      });

      try {
        await spawner(chunk, _coverArtCacheDirectory, receivePort.sendPort);
      } catch (e) {
        receivePort.close();
        finish(Err(UnexpectedFailure('Failed to spawn scan worker: $e')));
        break;
      }
    }

    if (activeWorkers == 0) {
      finish(const Ok(null));
    }

    return await completer.future;
  }

  /// Marks any active song (`is_missing = 0`) whose `file_path` is absent from
  /// [presentPaths] as `is_missing = 1`, without hard-deleting rows (preserving
  /// stable `songs.id` references across playlists, history, and metrics).
  Future<void> _markMissingNotIn(Set<String> presentPaths) async {
    final rows = await (_db.selectOnly(_db.songs)
          ..addColumns([_db.songs.id, _db.songs.filePath])
          ..where(_db.songs.isMissing.equals(false)))
        .get();

    final missingIds = <int>[];
    for (final row in rows) {
      final id = row.read(_db.songs.id);
      final path = row.read(_db.songs.filePath);
      if (id != null && path != null && !presentPaths.contains(path)) {
        missingIds.add(id);
      }
    }

    if (missingIds.isEmpty) {
      return;
    }

    const chunkSize = 500;
    await _trackDbWrite(() async {
      await _db.transaction(() async {
        for (var i = 0; i < missingIds.length; i += chunkSize) {
          final chunk = missingIds.sublist(
            i,
            math.min(i + chunkSize, missingIds.length),
          );
          await (_db.update(_db.songs)..where((t) => t.id.isIn(chunk))).write(
            const SongsCompanion(isMissing: Value(true)),
          );
        }
      });
    });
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
      skipUnchanged: false,
      markMissingOutsideScan: false,
    );
  }

  @override
  Future<Result<List<Song>, Failure>> getAllSongs({
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async {
    try {
      final query = _db.select(_db.songs)
        ..where((t) => t.isMissing.equals(false))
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

    if (terms.isEmpty) {
      return const Ok([]);
    }

    final ftsQuery = terms.map((t) => '"${_escapeFts5Term(t)}"*').join(' ');
    final (orderColumn, orderDir) = _orderClauseSql(
      sortOption,
      isAscending,
      alias: 's',
    );

    try {
      final rows = await _db
          .customSelect(
            'SELECT s.* FROM songs s '
            'JOIN songs_fts ON songs_fts.rowid = s.rowid '
            'WHERE songs_fts MATCH ? AND s.is_missing = 0 '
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

    if (terms.isEmpty) {
      return const Ok([]);
    }
    final ftsQuery = terms.map((t) => '"${_escapeFts5Term(t)}"*').join(' ');

    try {
      final rows = await _db.customSelect(
        'SELECT DISTINCT s.track_artist_id FROM songs s '
        'JOIN songs_fts ON songs_fts.rowid = s.rowid '
        'WHERE songs_fts MATCH ? AND s.is_missing = 0 '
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

    if (terms.isEmpty) {
      return const Ok([]);
    }
    final ftsQuery = terms.map((t) => '"${_escapeFts5Term(t)}"*').join(' ');

    try {
      final rows = await _db.customSelect(
        'SELECT DISTINCT s.album_id FROM songs s '
        'JOIN songs_fts ON songs_fts.rowid = s.rowid '
        'WHERE songs_fts MATCH ? AND s.album_id IS NOT NULL '
        'AND s.is_missing = 0 '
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
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      final q = _db.select(_db.songs)
        ..where((t) => t.isMissing.equals(false))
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
    final (orderColumn, orderDir) = _orderClauseSql(
      sortOption,
      isAscending,
      alias: 's',
    );

    return _db
        .customSelect(
          'SELECT s.* FROM songs s '
          'JOIN songs_fts ON songs_fts.rowid = s.rowid '
          'WHERE songs_fts MATCH ? AND s.is_missing = 0 '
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
            'SELECT COUNT(*) AS n FROM songs WHERE is_missing = 0',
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

    return _db
        .customSelect(
          'SELECT COUNT(*) AS n FROM songs s '
          'JOIN songs_fts ON songs_fts.rowid = s.rowid '
          'WHERE songs_fts MATCH ? AND s.is_missing = 0',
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
            ..where(_db.songs.isMissing.equals(false))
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
          'WHERE songs_fts MATCH ? AND s.is_missing = 0 '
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
          'FROM songs WHERE album_id IS NOT NULL AND is_missing = 0 '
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
    return _coalesceStream(
      _db.customSelect(
        'SELECT track_artist_id, album_id, cover_art_path FROM songs '
        'WHERE is_missing = 0',
        readsFrom: {_db.songs},
      ).watch(),
    ).asyncMap((rows) async {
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
    return _coalesceStream(
      _db.customSelect(
        'SELECT genre_names FROM songs WHERE is_missing = 0',
        readsFrom: {_db.songs},
      ).watch(),
    ).asyncMap((rows) async {
      try {
        final data = rows.map((r) => r.read<String>('genre_names')).toList();
        final genres = await Isolate.run(() => _computeGenres(data));
        return Ok(genres);
      } catch (e) {
        return Err(UnexpectedFailure('Failed to watch genres.', cause: e));
      }
    });
  }

  @override
  Stream<Result<List<FolderSummary>, Failure>> watchAllFolders() {
    return _coalesceStream(
      _db.customSelect(
        'SELECT file_path FROM songs WHERE is_missing = 0',
        readsFrom: {_db.songs},
      ).watch(),
    ).asyncMap((rows) async {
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
      ..where((t) =>
          t.trackArtistId.equals(artistId.value) & t.isMissing.equals(false));
    return query.watch().map((rows) => _mapRows(rows));
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByAlbum(AlbumId albumId) {
    final query = _db.select(_db.songs)
      ..where(
          (t) => t.albumId.equals(albumId.value) & t.isMissing.equals(false));
    return query.watch().map((rows) => _mapRows(rows));
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByFolder(String folderPath) {
    final normalized = p.normalize(folderPath);
    final prefix = normalized.endsWith(p.separator)
        ? normalized
        : '$normalized${p.separator}';
    final likePattern = '${_escapeLikePattern(prefix)}%';
    return _db
        .customSelect(
          "SELECT * FROM songs WHERE file_path LIKE ? ESCAPE '\\' "
          'AND is_missing = 0 ORDER BY file_path',
          variables: [Variable.withString(likePattern)],
          readsFrom: {_db.songs},
        )
        .watch()
        .map((rows) =>
            _mapRows(rows.map((row) => _db.songs.map(row.data)).toList()));
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByGenre(
    String genre, {
    required int offset,
    required int limit,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) {
    if (genre.isEmpty || limit <= 0 || offset < 0) {
      return Stream.value(const Ok(<Song>[]));
    }

    final (orderColumn, orderDir) = _orderClauseSql(sortOption, isAscending);

    return _db
        .customSelect(
          'SELECT * FROM songs '
          'WHERE is_missing = 0 AND INSTR(char(31) || genre_names || char(31), '
          'char(31) || ? || char(31)) > 0 '
          'ORDER BY $orderColumn $orderDir '
          'LIMIT ? OFFSET ?',
          variables: [
            Variable.withString(genre),
            Variable.withInt(limit),
            Variable.withInt(offset),
          ],
          readsFrom: {_db.songs},
        )
        .watch()
        .map((rows) {
          try {
            return _mapRows(rows.map((r) => _db.songs.map(r.data)).toList());
          } catch (e) {
            return Err(
              UnexpectedFailure('Failed to watch songs by genre.', cause: e),
            );
          }
        });
  }

  @override
  Stream<Result<int, Failure>> watchSongsCountByGenre(String genre) {
    if (genre.isEmpty) {
      return Stream.value(const Ok(0));
    }

    return _db
        .customSelect(
          'SELECT COUNT(*) AS n FROM songs '
          'WHERE is_missing = 0 AND INSTR(char(31) || genre_names || char(31), '
          'char(31) || ? || char(31)) > 0',
          variables: [Variable.withString(genre)],
          readsFrom: {_db.songs},
        )
        .watch()
        .map((rows) {
          try {
            return Ok(rows.first.data['n'] as int);
          } catch (e) {
            return Err(
              UnexpectedFailure('Failed to count songs by genre.', cause: e),
            );
          }
        });
  }

  @override
  Future<Result<List<Song>, Failure>> getSongsByGenre(
    String genre, {
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async {
    if (genre.isEmpty) {
      return const Ok(<Song>[]);
    }

    final (orderColumn, orderDir) = _orderClauseSql(sortOption, isAscending);

    try {
      final rows = await _db
          .customSelect(
            'SELECT * FROM songs '
            'WHERE is_missing = 0 AND INSTR(char(31) || genre_names || char(31), '
            'char(31) || ? || char(31)) > 0 '
            'ORDER BY $orderColumn $orderDir',
            variables: [Variable.withString(genre)],
            readsFrom: {_db.songs},
          )
          .map((row) => _db.songs.map(row.data))
          .get();
      return _mapRows(rows);
    } catch (e) {
      return Err(
        UnexpectedFailure('Failed to fetch songs by genre.', cause: e),
      );
    }
  }

  @override
  Stream<Result<List<Song>, Failure>> watchSongsByMultiArtist(
    String artistName, {
    MultiArtistRole role = MultiArtistRole.all,
    required int offset,
    required int limit,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) {
    if (limit <= 0 || offset < 0) {
      return Stream.value(const Ok(<Song>[]));
    }

    return _watchMatchingMultiArtistIds(
      artistName,
      role: role,
      sortOption: sortOption,
      isAscending: isAscending,
    ).asyncMap((idsResult) async {
      switch (idsResult) {
        case Err(:final error):
          return Err(error);
        case Ok(value: final ids):
          if (offset >= ids.length) {
            return const Ok(<Song>[]);
          }
          final end = math.min(offset + limit, ids.length);
          return _fetchSongsByOrderedIds(ids.sublist(offset, end));
      }
    });
  }

  @override
  Stream<Result<int, Failure>> watchSongsCountByMultiArtist(
    String artistName, {
    MultiArtistRole role = MultiArtistRole.all,
  }) {
    final normalizedTarget = normalizeArtist(artistName);
    if (normalizedTarget.isEmpty) {
      return Stream.value(const Ok(0));
    }

    final ftsQuery = _buildMultiArtistFtsQuery(artistName);
    final Selectable<QueryRow> query;
    if (ftsQuery != null) {
      query = _db.customSelect(
        'SELECT s.track_artist_id FROM songs s '
        'JOIN songs_fts ON songs_fts.rowid = s.rowid '
        'WHERE songs_fts MATCH ? AND s.is_missing = 0',
        variables: [Variable.withString(ftsQuery)],
        readsFrom: {_db.songs},
      );
    } else {
      query = _db.customSelect(
        'SELECT track_artist_id FROM songs WHERE is_missing = 0',
        readsFrom: {_db.songs},
      );
    }

    return query.watch().map((rows) {
      try {
        var count = 0;
        for (final row in rows) {
          final rawArtist = row.read<String>('track_artist_id');
          if (_matchesMultiArtist(rawArtist, normalizedTarget, role)) {
            count++;
          }
        }
        return Ok(count);
      } catch (e) {
        return Err(
          UnexpectedFailure('Failed to count songs by artist.', cause: e),
        );
      }
    });
  }

  @override
  Future<Result<List<Song>, Failure>> getSongsByMultiArtist(
    String artistName, {
    MultiArtistRole role = MultiArtistRole.all,
    SongSortOption sortOption = SongSortOption.title,
    bool isAscending = true,
  }) async {
    final normalizedTarget = normalizeArtist(artistName);
    if (normalizedTarget.isEmpty) {
      return const Ok(<Song>[]);
    }

    final (orderColumn, orderDir) = _orderClauseSql(
      sortOption,
      isAscending,
      alias: 's',
    );
    final ftsQuery = _buildMultiArtistFtsQuery(artistName);

    try {
      final List<QueryRow> rows;
      if (ftsQuery != null) {
        rows = await _db.customSelect(
          'SELECT s.id, s.track_artist_id FROM songs s '
          'JOIN songs_fts ON songs_fts.rowid = s.rowid '
          'WHERE songs_fts MATCH ? AND s.is_missing = 0 '
          'ORDER BY $orderColumn $orderDir',
          variables: [Variable.withString(ftsQuery)],
          readsFrom: {_db.songs},
        ).get();
      } else {
        rows = await _db.customSelect(
          'SELECT s.id, s.track_artist_id FROM songs s '
          'WHERE s.is_missing = 0 '
          'ORDER BY $orderColumn $orderDir',
          readsFrom: {_db.songs},
        ).get();
      }

      final matchingIds = <int>[];
      for (final row in rows) {
        final rawArtist = row.read<String>('track_artist_id');
        if (_matchesMultiArtist(rawArtist, normalizedTarget, role)) {
          matchingIds.add(row.read<int>('id'));
        }
      }
      return _fetchSongsByOrderedIds(matchingIds);
    } catch (e) {
      return Err(
        UnexpectedFailure('Failed to fetch songs by artist.', cause: e),
      );
    }
  }

  // --- Helpers ---

  Stream<Result<List<int>, Failure>> _watchMatchingMultiArtistIds(
    String artistName, {
    required MultiArtistRole role,
    required SongSortOption sortOption,
    required bool isAscending,
  }) {
    final normalizedTarget = normalizeArtist(artistName);
    if (normalizedTarget.isEmpty) {
      return Stream.value(const Ok(<int>[]));
    }

    final (orderColumn, orderDir) = _orderClauseSql(
      sortOption,
      isAscending,
      alias: 's',
    );
    final ftsQuery = _buildMultiArtistFtsQuery(artistName);

    final Selectable<QueryRow> query;
    if (ftsQuery != null) {
      query = _db.customSelect(
        'SELECT s.id, s.track_artist_id FROM songs s '
        'JOIN songs_fts ON songs_fts.rowid = s.rowid '
        'WHERE songs_fts MATCH ? AND s.is_missing = 0 '
        'ORDER BY $orderColumn $orderDir',
        variables: [Variable.withString(ftsQuery)],
        readsFrom: {_db.songs},
      );
    } else {
      query = _db.customSelect(
        'SELECT s.id, s.track_artist_id FROM songs s '
        'WHERE s.is_missing = 0 '
        'ORDER BY $orderColumn $orderDir',
        readsFrom: {_db.songs},
      );
    }

    return query.watch().map((rows) {
      try {
        final ids = <int>[];
        for (final row in rows) {
          final rawArtist = row.read<String>('track_artist_id');
          if (_matchesMultiArtist(rawArtist, normalizedTarget, role)) {
            ids.add(row.read<int>('id'));
          }
        }
        return Ok(ids);
      } catch (e) {
        return Err(
          UnexpectedFailure('Failed to watch songs by artist.', cause: e),
        );
      }
    });
  }

  Future<Result<List<Song>, Failure>> _fetchSongsByOrderedIds(
    List<int> ids,
  ) async {
    if (ids.isEmpty) {
      return const Ok(<Song>[]);
    }
    try {
      final byId = <int, SongRow>{};
      const chunkSize = 500;
      for (var i = 0; i < ids.length; i += chunkSize) {
        final chunk = ids.sublist(i, math.min(i + chunkSize, ids.length));
        final rows =
            await (_db.select(_db.songs)..where((t) => t.id.isIn(chunk))).get();
        for (final row in rows) {
          byId[row.id] = row;
        }
      }
      final orderedRows = <SongRow>[
        for (final id in ids)
          if (byId.containsKey(id)) byId[id]!,
      ];
      return _mapRows(orderedRows);
    } catch (e) {
      return Err(
        UnexpectedFailure('Failed to fetch songs by ids.', cause: e),
      );
    }
  }

  String? _buildMultiArtistFtsQuery(String artistName) {
    final tokens = RegExp(r'[\p{L}\p{N}]+', unicode: true)
        .allMatches(artistName)
        .map((m) => m.group(0)!)
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) {
      return null;
    }
    return tokens
        .map((t) => 'track_artist_id : "${_escapeFts5Term(t)}"')
        .join(' ');
  }

  (String, String) _orderClauseSql(
    SongSortOption option,
    bool isAscending, {
    String alias = '',
  }) {
    final prefix = alias.isEmpty ? '' : '$alias.';
    final orderColumn = switch (option) {
      SongSortOption.title => 'LOWER(${prefix}title)',
      SongSortOption.artist => 'LOWER(${prefix}track_artist_id)',
      SongSortOption.album => 'LOWER(${prefix}album_id)',
      SongSortOption.year => '${prefix}year',
      SongSortOption.duration => '${prefix}duration_ms',
      SongSortOption.dateAdded => '${prefix}date_added_utc_ms',
    };
    final orderDir = isAscending ? 'ASC' : 'DESC';
    return (orderColumn, orderDir);
  }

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

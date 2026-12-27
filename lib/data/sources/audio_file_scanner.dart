import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../domain/entities/audio_format.dart';

/// Counters for one directory-walking pass.
/// `calls` counts `_scanRecursive` entries and attempted real-path resolutions.
class AudioFileScannerProfile {
  int elapsedMicroseconds = 0;
  int calls = 0;
  int filesProcessed = 0;
}

class AudioFileScanner {
  const AudioFileScanner({this.profile});

  final AudioFileScannerProfile? profile;

  static const _extensionToFormat = <String, AudioFormat>{
    '.mp3': AudioFormat.mp3,
    '.m4a': AudioFormat.aac,
    '.aac': AudioFormat.aac,
    '.flac': AudioFormat.flac,
    '.opus': AudioFormat.opus,
    '.ogg': AudioFormat.vorbis,
    '.oga': AudioFormat.vorbis,
    '.wav': AudioFormat.wav,
    '.wma': AudioFormat.wma,
    '.aiff': AudioFormat.aiff,
    '.aif': AudioFormat.aiff,
    '.eac3': AudioFormat.eac3,
    '.ec3': AudioFormat.eac3,
    '.ac4': AudioFormat.ac4,
    '.webm': AudioFormat.webm,
    '.alac': AudioFormat.aac,
    '.m4b': AudioFormat.aac,
    '.mp4': AudioFormat.aac,
    '.ape': AudioFormat.wav,
    '.dsf': AudioFormat.wav,
    '.m4v': AudioFormat.aac,
  };

  /// Returns a Stream that yields files as soon as they are discovered.
  /// This prevents the UI from hanging while scanning massive directories.
  Stream<(String path, AudioFormat format)> scan(
    String directoryPath, {
    Set<String> excludedPaths = const {},
  }) async* {
    final walkWatch = profile == null ? null : (Stopwatch()..start());
    try {
      final dir = Directory(directoryPath);
      if (!await dir.exists()) {
        return;
      }

      final normalizedExcluded = _normalizeExcludedPaths(excludedPaths);
      final visited = <String>{};
      yield* _scanRecursive(dir, normalizedExcluded, visited);
    } finally {
      if (walkWatch != null) {
        walkWatch.stop();
        profile!.elapsedMicroseconds += walkWatch.elapsedMicroseconds;
      }
    }
  }

  Set<String> _normalizeExcludedPaths(Set<String> rawExcluded) {
    final normalized = <String>{};
    for (final raw in rawExcluded) {
      if (raw.trim().isEmpty) {
        continue;
      }
      final norm = p.normalize(p.absolute(raw));
      normalized.add(norm);
      try {
        normalized.add(p.normalize(Directory(raw).resolveSymbolicLinksSync()));
      } catch (_) {
        // Folder may not exist or may be unreadable; keep normalized path.
      }
    }
    return normalized;
  }

  Stream<(String path, AudioFormat format)> _scanRecursive(
    Directory dir,
    Set<String> excludedPaths,
    Set<String> visited,
  ) async* {
    if (profile != null) {
      profile!.calls++; // `_scanRecursive` invocation.
    }
    final normalizedDirPath = p.normalize(p.absolute(dir.path));
    if (excludedPaths.contains(normalizedDirPath)) {
      return;
    }

    try {
      if (profile != null) {
        profile!.calls++; // Directory `resolveSymbolicLinksSync`.
      }
      final canonicalPath = p.normalize(dir.resolveSymbolicLinksSync());
      if (excludedPaths.contains(canonicalPath) ||
          visited.contains(canonicalPath)) {
        return;
      }
      visited.add(canonicalPath);

      await for (final entity
          in dir.list(recursive: false, followLinks: false)) {
        if (entity is Directory) {
          yield* _scanRecursive(entity, excludedPaths, visited);
        } else if (entity is Link) {
          final targetType =
              FileSystemEntity.typeSync(entity.path, followLinks: true);
          if (targetType == FileSystemEntityType.directory) {
            yield* _scanRecursive(
                Directory(entity.path), excludedPaths, visited);
          } else if (targetType == FileSystemEntityType.file) {
            final resolvedPath = _canonicalFilePath(File(entity.path));
            final format = formatForPath(resolvedPath);
            if (format != null) {
              if (profile != null) {
                profile!.filesProcessed++;
              }
              yield (resolvedPath, format);
            }
          }
        } else if (entity is File) {
          // Directory `canonicalPath` is already resolved once per folder, so
          // regular files avoid per-file `resolveSymbolicLinksSync` syscalls.
          final normalizedPath =
              p.normalize(p.join(canonicalPath, p.basename(entity.path)));
          final format = formatForPath(normalizedPath);
          if (format != null) {
            if (profile != null) {
              profile!.filesProcessed++;
            }
            yield (normalizedPath, format);
          }
        }
      }
    } catch (e) {
      debugPrint('Skipping directory ${dir.path} due to error: $e');
    }
  }

  String _canonicalFilePath(File file) {
    try {
      if (profile != null) {
        profile!.calls++; // File `resolveSymbolicLinksSync`.
      }
      return p.normalize(file.resolveSymbolicLinksSync());
    } catch (_) {
      return p.normalize(p.absolute(file.path));
    }
  }

  AudioFormat? formatForPath(String path) {
    return _extensionToFormat[p.extension(path).toLowerCase()];
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

class CrashLogger {
  const CrashLogger._();

  static File? _logFile;
  static Future<void> _writeQueue = Future<void>.value();
  static const int _defaultMaxLogSize = 2 * 1024 * 1024; // 2 MB

  @visibleForTesting
  static int maxLogSizeBytes = _defaultMaxLogSize;

  @visibleForTesting
  static Future<void> flush() => _writeQueue;

  static void init(String supportDirPath) {
    _logFile = File(p.join(supportDirPath, 'nexo_crash.log'));

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      _logError('FlutterError', details.exception, details.stack);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      _logError('PlatformDispatcher', error, stack);
      return true;
    };
  }

  static Future<void> _rotateIfOversized(File file) async {
    if (!await file.exists()) {
      return;
    }
    final length = await file.length();
    if (length <= maxLogSizeBytes) {
      return;
    }

    final keepBytes = maxLogSizeBytes ~/ 2;
    String keptTail = '';
    if (keepBytes > 0) {
      final raf = await file.open(mode: FileMode.read);
      try {
        final start = length > keepBytes ? length - keepBytes : 0;
        await raf.setPosition(start);
        final rawTail = await raf.read(length - start);
        final decoded = utf8.decode(rawTail, allowMalformed: true);
        final firstNewline = decoded.indexOf('\n');
        if (firstNewline != -1 && firstNewline + 1 < decoded.length) {
          keptTail = decoded.substring(firstNewline + 1);
        }
      } finally {
        await raf.close();
      }
    }

    await file.writeAsString(
      '--- LOG ROTATED ---\n$keptTail',
      flush: true,
    );
  }

  static void _enqueueAppend(String entry, {bool logFailure = false}) {
    final file = _logFile;
    if (file == null) {
      return;
    }
    _writeQueue = _writeQueue.then((_) async {
      try {
        await _rotateIfOversized(file);
        await file.writeAsString(entry, mode: FileMode.append);
      } catch (e) {
        if (logFailure) {
          debugPrint('Failed to write crash log: $e');
        }
      }
    });
  }

  static void _logError(String type, Object error, StackTrace? stack) {
    final timestamp = DateTime.now().toUtc().toIso8601String();
    final logEntry = '[$timestamp] [$type]\n$error\n$stack\n\n';
    _enqueueAppend(logEntry, logFailure: true);
  }

  /// Queues an informational line to the crash log without blocking the UI
  /// isolate. Never throws: a failure to log must never abort the caller
  /// (including database migrations).
  static void logEvent(String category, String message) {
    final timestamp = DateTime.now().toUtc().toIso8601String();
    _enqueueAppend('[$timestamp] [$category] $message\n');
  }

  static Future<String> readLog() async {
    await _writeQueue;
    final file = _logFile;
    if (file == null) {
      return 'No crash logs found. The app is running smoothly!';
    }
    try {
      if (await file.exists()) {
        return await file.readAsString();
      }
      return 'No crash logs found. The app is running smoothly!';
    } catch (e) {
      return 'Error reading crash log: $e';
    }
  }

  static Future<void> clearLog() async {
    final file = _logFile;
    if (file == null) {
      return;
    }
    _writeQueue = _writeQueue.then((_) async {
      try {
        if (await file.exists()) {
          await file.delete();
        }
      } catch (e) {
        debugPrint('Failed to clear crash log: $e');
      }
    });
    await _writeQueue;
  }
}

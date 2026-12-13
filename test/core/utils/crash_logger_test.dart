import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/utils/crash_logger.dart';

void main() {
  late Directory logDir;

  setUpAll(() async {
    logDir = await Directory.systemTemp.createTemp('nexo_crash_logger_test_');
    final prevFlutterError = FlutterError.onError;
    final prevPlatformError = PlatformDispatcher.instance.onError;
    CrashLogger.init(logDir.path);
    FlutterError.onError = prevFlutterError;
    PlatformDispatcher.instance.onError = prevPlatformError;
  });

  tearDownAll(() async {
    if (await logDir.exists()) {
      await logDir.delete(recursive: true);
    }
  });

  setUp(() async {
    await CrashLogger.clearLog();
  });

  tearDown(() {
    CrashLogger.maxLogSizeBytes = 2 * 1024 * 1024;
  });

  group('CrashLogger', () {
    test('logEvent writes timestamped category and message', () async {
      CrashLogger.logEvent('perf_sample', 'rss_mb=42.0');

      final content = await CrashLogger.readLog();
      expect(content, contains('[perf_sample] rss_mb=42.0'));
    });

    test('logEvent rotates log file when exceeding maxLogSizeBytes', () async {
      CrashLogger.maxLogSizeBytes = 128;

      CrashLogger.logEvent('test', 'A' * 200);
      CrashLogger.logEvent('test', 'after_rotation');

      final content = await CrashLogger.readLog();
      expect(content, startsWith('--- LOG ROTATED ---\n'));
      expect(content, isNot(contains('A' * 200)));
      expect(content, contains('after_rotation'));
    });

    test('clearLog removes the log file', () async {
      CrashLogger.logEvent('test', 'temporary');
      await CrashLogger.clearLog();

      final content = await CrashLogger.readLog();
      expect(content, 'No crash logs found. The app is running smoothly!');
    });
  });
}

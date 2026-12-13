import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/utils/performance_monitor.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('PerformanceMonitor', () {
    test('sampleNow logs rss_mb, max_rss_mb, and image cache metrics',
        () async {
      final logs = <({String category, String message})>[];
      final monitor = PerformanceMonitor.createForTest(
        isAndroid: false,
        logEvent: (category, message) {
          logs.add((category: category, message: message));
        },
      );
      addTearDown(monitor.dispose);

      await monitor.sampleNow(tag: 'desktop_check');

      expect(logs, hasLength(1));
      expect(logs.single.category, 'perf_sample');
      expect(logs.single.message, contains('tag=desktop_check'));
      expect(logs.single.message, contains('rss_mb='));
      expect(logs.single.message, contains('max_rss_mb='));
      expect(logs.single.message, contains('img_cache_mb='));
      expect(logs.single.message, isNot(contains('pss_mb=')));
    });

    test(
        'sampleNow logs Android PSS, available memory, and computes cpu_pct '
        'from delta CPU time', () async {
      final logs = <({String category, String message})>[];
      var currentWallMs = 10000;
      var currentCpuMs = 1000;

      final monitor = PerformanceMonitor.createForTest(
        isAndroid: true,
        nowMs: () => currentWallMs,
        processorCount: () => 8,
        metricsFetcher: () async => <Object?, Object?>{
          'totalPssKb': 87040, // 85.0 MB
          'nativePssKb': 40960, // 40.0 MB
          'dalvikPssKb': 10240, // 10.0 MB
          'availMemBytes': 512 * 1024 * 1024,
          'lowMemory': false,
          'processCpuTimeMs': currentCpuMs,
        },
        logEvent: (category, message) {
          logs.add((category: category, message: message));
        },
      );
      addTearDown(monitor.dispose);

      await monitor.sampleNow(tag: 'first');
      expect(logs.last.message, contains('pss_mb=85.0'));
      expect(logs.last.message, contains('native_pss_mb=40.0'));
      expect(logs.last.message, contains('dalvik_pss_mb=10.0'));
      expect(logs.last.message, contains('sys_avail_mb=512.0'));
      expect(logs.last.message, contains('low_mem=false'));
      expect(logs.last.message, isNot(contains('cpu_pct=')));

      currentWallMs += 30000;
      currentCpuMs += 24000; // 24000 / (30000 * 8) = 10.0%
      await monitor.sampleNow(tag: 'second');

      expect(logs.last.message, contains('cpu_pct=10.0'));
    });

    test('sampleNow swallows platform channel errors without throwing',
        () async {
      final logs = <({String category, String message})>[];
      final monitor = PerformanceMonitor.createForTest(
        isAndroid: true,
        metricsFetcher: () async => throw StateError('channel error'),
        logEvent: (category, message) {
          logs.add((category: category, message: message));
        },
      );
      addTearDown(monitor.dispose);

      await monitor.sampleNow(tag: 'fallback');

      expect(logs, hasLength(1));
      expect(logs.single.message, contains('rss_mb='));
    });

    test('lifecycle paused stops timer and resumed restarts it', () async {
      final logs = <({String category, String message})>[];
      final monitor = PerformanceMonitor.createForTest(
        interval: const Duration(seconds: 30),
        isAndroid: false,
        logEvent: (category, message) {
          logs.add((category: category, message: message));
        },
      );
      addTearDown(monitor.dispose);

      expect(monitor.isTimerActiveForTest, isFalse);

      monitor.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(monitor.isTimerActiveForTest, isTrue);

      monitor.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(monitor.isTimerActiveForTest, isFalse);

      await pumpEventQueue();
      expect(logs.any((e) => e.message.contains('tag=resume')), isTrue);
    });
  });
}

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'crash_logger.dart';

typedef SystemMetricsFetcher = Future<Map<Object?, Object?>?> Function();

/// Periodically logs real, OS-reported memory and CPU telemetry into
/// [CrashLogger] while the app is active in the foreground.
///
/// Zero network usage, zero background wakeups: pauses its timer automatically
/// when the app enters background lifecycle states.
class PerformanceMonitor with WidgetsBindingObserver {
  PerformanceMonitor._({
    required this.interval,
    SystemMetricsFetcher? metricsFetcher,
    bool? isAndroidOverride,
    int Function()? nowMs,
    int Function()? processorCount,
    void Function(String category, String message)? logEvent,
  })  : _metricsFetcher = metricsFetcher ?? _defaultMetricsFetcher,
        _isAndroid = isAndroidOverride ?? Platform.isAndroid,
        _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
        _processorCount = processorCount ?? (() => Platform.numberOfProcessors),
        _logEvent = logEvent ?? CrashLogger.logEvent;

  static const MethodChannel _channel =
      MethodChannel('io.github.yisus.nexo/performance_metrics');

  static PerformanceMonitor? _instance;

  final Duration interval;
  final SystemMetricsFetcher _metricsFetcher;
  final bool _isAndroid;
  final int Function() _nowMs;
  final int Function() _processorCount;
  final void Function(String category, String message) _logEvent;

  Timer? _timer;
  bool _isSampling = false;
  int? _lastCpuMs;
  int? _lastWallMs;

  static Future<Map<Object?, Object?>?> _defaultMetricsFetcher() async {
    if (!Platform.isAndroid) {
      return null;
    }
    return _channel
        .invokeMethod<Map<Object?, Object?>>('getPerformanceMetrics');
  }

  static void start({
    Duration interval = const Duration(seconds: 30),
  }) {
    stop();
    final monitor = PerformanceMonitor._(interval: interval);
    _instance = monitor;
    WidgetsBinding.instance.addObserver(monitor);
    monitor._startTimer();
    unawaited(monitor.sampleNow(tag: 'boot'));
  }

  static void stop() {
    final current = _instance;
    if (current != null) {
      current.dispose();
      _instance = null;
    }
  }

  @visibleForTesting
  static PerformanceMonitor createForTest({
    Duration interval = const Duration(seconds: 30),
    SystemMetricsFetcher? metricsFetcher,
    bool isAndroid = false,
    int Function()? nowMs,
    int Function()? processorCount,
    void Function(String category, String message)? logEvent,
  }) {
    return PerformanceMonitor._(
      interval: interval,
      metricsFetcher: metricsFetcher,
      isAndroidOverride: isAndroid,
      nowMs: nowMs,
      processorCount: processorCount,
      logEvent: logEvent,
    );
  }

  void _startTimer() {
    if (_timer != null) {
      return;
    }
    _timer = Timer.periodic(interval, (_) {
      unawaited(sampleNow(tag: 'periodic'));
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @visibleForTesting
  bool get isTimerActiveForTest => _timer?.isActive ?? false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _startTimer();
        unawaited(sampleNow(tag: 'resume'));
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _stopTimer();
    }
  }

  Future<void> sampleNow({String tag = 'periodic'}) async {
    if (_isSampling) {
      return;
    }
    _isSampling = true;
    try {
      final rssMb = _bytesToMb(ProcessInfo.currentRss);
      final maxRssMb = _bytesToMb(ProcessInfo.maxRss);

      String imgCacheMb = 'na';
      int imgCount = 0;
      try {
        final cache = PaintingBinding.instance.imageCache;
        imgCacheMb = _bytesToMb(cache.currentSizeBytes);
        imgCount = cache.currentSize;
      } catch (_) {}

      final parts = <String>[
        'tag=$tag',
        'rss_mb=$rssMb',
        'max_rss_mb=$maxRssMb',
        'img_cache_mb=$imgCacheMb',
        'img_count=$imgCount',
      ];

      if (_isAndroid) {
        try {
          final metrics = await _metricsFetcher();
          if (metrics != null) {
            final totalPssKb = _asInt(metrics['totalPssKb']);
            final nativePssKb = _asInt(metrics['nativePssKb']);
            final dalvikPssKb = _asInt(metrics['dalvikPssKb']);
            final availMemBytes = _asInt(metrics['availMemBytes']);
            final lowMemory = metrics['lowMemory'];
            final cpuMs = _asInt(metrics['processCpuTimeMs']);

            if (totalPssKb != null) {
              parts.add('pss_mb=${(totalPssKb / 1024).toStringAsFixed(1)}');
            }
            if (nativePssKb != null) {
              parts.add(
                'native_pss_mb=${(nativePssKb / 1024).toStringAsFixed(1)}',
              );
            }
            if (dalvikPssKb != null) {
              parts.add(
                'dalvik_pss_mb=${(dalvikPssKb / 1024).toStringAsFixed(1)}',
              );
            }
            if (availMemBytes != null) {
              parts.add('sys_avail_mb=${_bytesToMb(availMemBytes)}');
            }
            if (lowMemory is bool) {
              parts.add('low_mem=$lowMemory');
            }
            if (cpuMs != null) {
              final wallMs = _nowMs();
              final prevCpu = _lastCpuMs;
              final prevWall = _lastWallMs;
              _lastCpuMs = cpuMs;
              _lastWallMs = wallMs;

              if (prevCpu != null && prevWall != null && wallMs > prevWall) {
                final cores = _processorCount() < 1 ? 1 : _processorCount();
                final deltaWall = wallMs - prevWall;
                final deltaCpu = (cpuMs - prevCpu).clamp(0, deltaWall * cores);
                final cpuPct = (deltaCpu / (deltaWall * cores)) * 100.0;
                parts.add('cpu_pct=${cpuPct.toStringAsFixed(1)}');
              }
            }
          }
        } catch (_) {
          // Best-effort telemetry must never disrupt the app.
        }
      }

      _logEvent('perf_sample', parts.join(' '));
    } finally {
      _isSampling = false;
    }
  }

  void dispose() {
    _stopTimer();
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (_) {}
  }

  static String _bytesToMb(int bytes) {
    return (bytes / (1024 * 1024)).toStringAsFixed(1);
  }

  static int? _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return null;
  }
}

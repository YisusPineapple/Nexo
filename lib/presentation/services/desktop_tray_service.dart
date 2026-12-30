import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/utils/crash_logger.dart';

/// Desktop (Linux / Windows) system-tray and close-to-tray coordinator.
///
/// Decoupled from data-layer audio classes via callbacks and streams so
/// presentation rules (`AGENTS.md` §2) remain clean and failure to acquire a
/// system tray (e.g. minimal WMs without tray support) automatically disables
/// close interception so the user can never be trapped without a window.
class DesktopTrayService with TrayListener, WindowListener {
  bool _windowInitialized = false;
  bool _isTrayAvailable = false;
  bool _minimizeToTrayOnClose = true;
  bool _isPlaying = false;
  String? _currentTitle;
  bool _isQuitting = false;

  VoidCallback? _onPlayPause;
  VoidCallback? _onNext;
  VoidCallback? _onPrevious;
  Future<void> Function()? _onBeforeQuit;

  StreamSubscription<bool>? _playingSub;
  StreamSubscription<String?>? _titleSub;

  bool get isTrayAvailable => _isTrayAvailable;

  Future<void> init({
    required bool minimizeToTrayOnClose,
    required Stream<bool> playingStream,
    required Stream<String?> titleStream,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onPrevious,
    Future<void> Function()? onBeforeQuit,
  }) async {
    if (!Platform.isLinux && !Platform.isWindows) {
      return;
    }

    _minimizeToTrayOnClose = minimizeToTrayOnClose;
    _onPlayPause = onPlayPause;
    _onNext = onNext;
    _onPrevious = onPrevious;
    _onBeforeQuit = onBeforeQuit;

    try {
      await windowManager.ensureInitialized();
      windowManager.addListener(this);
      _windowInitialized = true;
    } catch (e) {
      CrashLogger.logEvent(
        'desktop.window_manager_init_failed',
        '${e.runtimeType}: $e',
      );
      return;
    }

    try {
      trayManager.addListener(this);
      await trayManager.setIcon(
        Platform.isWindows ? 'assets/icon.ico' : 'assets/icon.png',
      );
      try {
        await trayManager.setToolTip('Nexo');
      } catch (_) {}
      _isTrayAvailable = true;
      await _rebuildMenu();
    } catch (e) {
      _isTrayAvailable = false;
      CrashLogger.logEvent(
        'desktop.tray_init_failed',
        'Disabling minimize-to-tray fallback (${e.runtimeType}): $e',
      );
    }

    await setMinimizeToTrayOnClose(_minimizeToTrayOnClose);

    _playingSub = playingStream.listen((playing) {
      if (_isPlaying == playing) {
        return;
      }
      _isPlaying = playing;
      unawaited(_rebuildMenu());
    });

    _titleSub = titleStream.listen((title) {
      if (_currentTitle == title) {
        return;
      }
      _currentTitle = title;
      unawaited(_rebuildMenu());
    });
  }

  Future<void> setMinimizeToTrayOnClose(bool enabled) async {
    _minimizeToTrayOnClose = enabled;
    if (!_windowInitialized) {
      return;
    }
    try {
      await windowManager.setPreventClose(enabled && _isTrayAvailable);
    } catch (e) {
      CrashLogger.logEvent(
        'desktop.prevent_close_failed',
        '${e.runtimeType}: $e',
      );
    }
  }

  Future<void> showWindow() async {
    if (!_windowInitialized) {
      return;
    }
    try {
      if (await windowManager.isMinimized()) {
        await windowManager.restore();
      }
      await windowManager.show();
      await windowManager.focus();
    } catch (e) {
      CrashLogger.logEvent(
        'desktop.show_window_failed',
        '${e.runtimeType}: $e',
      );
    }
  }

  Future<void> _rebuildMenu() async {
    if (!_isTrayAvailable || _isQuitting) {
      return;
    }

    final title = _currentTitle?.trim();
    final hasTrack = title != null && title.isNotEmpty;
    final displayTitle = hasTrack
        ? (title.length > 36 ? '${title.substring(0, 35)}…' : title)
        : null;

    final menu = Menu(
      items: [
        if (displayTitle != null) ...[
          MenuItem(
            key: 'now_playing_label',
            label: displayTitle,
            disabled: true,
          ),
          MenuItem.separator(),
        ],
        MenuItem(key: 'show', label: 'Show Nexo'),
        MenuItem.separator(),
        MenuItem(
          key: 'play_pause',
          label: _isPlaying ? 'Pause' : 'Play',
        ),
        MenuItem(key: 'next', label: 'Next'),
        MenuItem(key: 'prev', label: 'Previous'),
        MenuItem.separator(),
        MenuItem(key: 'quit', label: 'Quit'),
      ],
    );

    try {
      await trayManager.setContextMenu(menu);
    } catch (e) {
      CrashLogger.logEvent(
        'desktop.tray_menu_failed',
        '${e.runtimeType}: $e',
      );
    }
  }

  Future<void> quitApp() async {
    if (_isQuitting) {
      return;
    }
    _isQuitting = true;

    try {
      await dispose();
    } catch (_) {}

    try {
      await _onBeforeQuit?.call();
    } catch (_) {}

    if (_windowInitialized) {
      try {
        await windowManager.setPreventClose(false);
        await windowManager.destroy();
        return;
      } catch (e) {
        CrashLogger.logEvent(
          'desktop.window_destroy_failed',
          '${e.runtimeType}: $e',
        );
      }
    }
    exit(0);
  }

  @override
  Future<void> onWindowClose() async {
    if (_minimizeToTrayOnClose && _isTrayAvailable) {
      await windowManager.hide();
      return;
    }
    await quitApp();
  }

  @override
  void onTrayIconMouseDown() {
    if (Platform.isWindows) {
      unawaited(showWindow());
    } else {
      unawaited(trayManager.popUpContextMenu());
    }
  }

  @override
  void onTrayIconRightMouseDown() {
    unawaited(trayManager.popUpContextMenu());
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show':
        unawaited(showWindow());
      case 'play_pause':
        _onPlayPause?.call();
      case 'next':
        _onNext?.call();
      case 'prev':
        _onPrevious?.call();
      case 'quit':
        unawaited(quitApp());
    }
  }

  Future<void> dispose() async {
    await _playingSub?.cancel();
    await _titleSub?.cancel();
    _playingSub = null;
    _titleSub = null;

    if (_windowInitialized) {
      windowManager.removeListener(this);
    }
    if (_isTrayAvailable) {
      trayManager.removeListener(this);
      try {
        await trayManager.destroy();
      } catch (_) {}
      _isTrayAvailable = false;
    }
  }
}

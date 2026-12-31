import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Fixed desktop playback shortcuts.
enum PlaybackShortcut {
  togglePlayPause,
  next,
  previous,
  seekForward,
  seekBackward,
  volumeUp,
  volumeDown,
}

/// Next volume (as a fraction, `1.0` = 100%) for one keyboard step.
///
/// A step never crosses [warningPercent] from below: the keyboard stops at the
/// threshold and reports `blocked`. `0` disables the threshold. A volume that
/// is already above the threshold can keep going up.
({double volume, bool blocked}) stepVolume({
  required double current,
  required bool up,
  required bool fine,
  required int warningPercent,
  required double min,
  required double max,
}) {
  const epsilon = 0.0001;
  final step = fine ? 0.01 : 0.05;
  final raw = up ? current + step : current - step;
  final next = ((raw * 100).round() / 100).clamp(min, max);
  final limit = warningPercent / 100;

  if (up &&
      warningPercent > 0 &&
      current <= limit + epsilon &&
      next > limit + epsilon) {
    return (volume: limit, blocked: true);
  }
  return (volume: next, blocked: false);
}

/// Translates key events into [PlaybackShortcut]s.
///
/// Must sit between `WidgetsApp` and the `Navigator` (`MaterialApp.builder`),
/// so it covers every route and runs before the default Space / arrow
/// bindings. Keys are left untouched while a text field has focus.
class DesktopKeyboardShortcuts extends StatelessWidget {
  const DesktopKeyboardShortcuts({
    super.key,
    required this.onShortcut,
    required this.child,
  });

  /// Returns `false` when the shortcut does not apply, so the key propagates.
  final bool Function(PlaybackShortcut shortcut) onShortcut;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _handleKeyEvent,
      child: child,
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        keyboard.isShiftPressed ||
        _isEditingText()) {
      return KeyEventResult.ignored;
    }

    final shortcut = _resolve(event.logicalKey, keyboard.isControlPressed);
    if (shortcut == null) {
      return KeyEventResult.ignored;
    }

    // Holding a key must not flicker play/pause or skip through the queue.
    final isOneShot = shortcut == PlaybackShortcut.togglePlayPause ||
        shortcut == PlaybackShortcut.next ||
        shortcut == PlaybackShortcut.previous;
    if (event is KeyRepeatEvent && isOneShot) {
      return KeyEventResult.handled;
    }

    return onShortcut(shortcut)
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  bool _isEditingText() {
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused == null) {
      return false;
    }
    return focused.widget is EditableText ||
        focused.findAncestorStateOfType<EditableTextState>() != null;
  }

  PlaybackShortcut? _resolve(LogicalKeyboardKey key, bool control) {
    if (control) {
      if (key == LogicalKeyboardKey.arrowRight) {
        return PlaybackShortcut.next;
      }
      if (key == LogicalKeyboardKey.arrowLeft) {
        return PlaybackShortcut.previous;
      }
      if (key == LogicalKeyboardKey.arrowUp) {
        return PlaybackShortcut.volumeUp;
      }
      if (key == LogicalKeyboardKey.arrowDown) {
        return PlaybackShortcut.volumeDown;
      }
      return null;
    }
    if (key == LogicalKeyboardKey.space) {
      return PlaybackShortcut.togglePlayPause;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      return PlaybackShortcut.seekForward;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      return PlaybackShortcut.seekBackward;
    }
    return null;
  }
}

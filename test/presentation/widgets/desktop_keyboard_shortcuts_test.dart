import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/presentation/widgets/desktop_keyboard_shortcuts.dart';

void main() {
  late List<PlaybackShortcut> received;
  late int buttonPresses;

  setUp(() {
    received = [];
    buttonPresses = 0;
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => DesktopKeyboardShortcuts(
          onShortcut: (shortcut) {
            received.add(shortcut);
            return true;
          },
          child: child!,
        ),
        home: Scaffold(
          body: Column(
            children: [
              const TextField(),
              TextButton(
                onPressed: () => buttonPresses++,
                child: const Text('Button'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> sendWithModifier(
    WidgetTester tester,
    LogicalKeyboardKey modifier,
    LogicalKeyboardKey key,
  ) async {
    await tester.sendKeyDownEvent(modifier);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(modifier);
  }

  testWidgets('maps plain keys', (tester) async {
    await pumpApp(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);

    expect(received, [
      PlaybackShortcut.togglePlayPause,
      PlaybackShortcut.seekForward,
      PlaybackShortcut.seekBackward,
    ]);
  });

  testWidgets('maps Ctrl + arrows', (tester) async {
    await pumpApp(tester);

    for (final key in [
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowDown,
    ]) {
      await sendWithModifier(tester, LogicalKeyboardKey.controlLeft, key);
    }

    expect(received, [
      PlaybackShortcut.next,
      PlaybackShortcut.previous,
      PlaybackShortcut.volumeUp,
      PlaybackShortcut.volumeDown,
    ]);
  });

  testWidgets('does not repeat play/pause while held', (tester) async {
    await pumpApp(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);

    expect(received, [PlaybackShortcut.togglePlayPause]);
  });

  testWidgets('ignores keys while a text field has focus', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(TextField));
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await sendWithModifier(
      tester,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.arrowRight,
    );

    expect(received, isEmpty);
  });

  testWidgets('ignores Shift combinations', (tester) async {
    await pumpApp(tester);

    await sendWithModifier(
      tester,
      LogicalKeyboardKey.shiftLeft,
      LogicalKeyboardKey.space,
    );

    expect(received, isEmpty);
  });

  testWidgets('Space controls playback, not the focused button',
      (tester) async {
    await pumpApp(tester);
    Focus.of(tester.element(find.text('Button'))).requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();

    expect(received, [PlaybackShortcut.togglePlayPause]);
    expect(buttonPresses, 0);
  });

  group('stepVolume', () {
    ({double volume, bool blocked}) step(
      double current, {
      bool up = true,
      bool fine = false,
      int warningPercent = 0,
    }) {
      return stepVolume(
        current: current,
        up: up,
        fine: fine,
        warningPercent: warningPercent,
        min: 0,
        max: 1,
      );
    }

    test('uses 5% or 1% steps within bounds', () {
      expect(step(0.5).volume, 0.55);
      expect(step(0.5, fine: true).volume, 0.51);
      expect(step(1).volume, 1);
      expect(step(0.02, up: false).volume, 0);
    });

    test('stops at the loud volume threshold', () {
      expect(step(0.68, warningPercent: 70), (volume: 0.7, blocked: true));
      expect(step(0.7, warningPercent: 70), (volume: 0.7, blocked: true));
    });

    test('keeps going when already above the threshold', () {
      expect(step(0.8, warningPercent: 70), (volume: 0.85, blocked: false));
    });
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _extractMainDartChannelId(String source) {
  final match = RegExp(
    r'''androidNotificationChannelId:\s*['"]([^'"]+)['"]''',
  ).firstMatch(source);
  expect(
    match,
    isNotNull,
    reason:
        'lib/main.dart must define AudioServiceConfig.androidNotificationChannelId.',
  );
  return match!.group(1)!;
}

String _extractMainActivityChannelId(String source) {
  final match = RegExp(
    r'private\s+const\s+val\s+AUDIO_CHANNEL_ID\s*=\s*"([^"]+)"',
  ).firstMatch(source);
  expect(
    match,
    isNotNull,
    reason: 'MainActivity.kt must define AUDIO_CHANNEL_ID.',
  );
  return match!.group(1)!;
}

void main() {
  group('Android notification channel alignment', () {
    final mainDartFile = File('lib/main.dart');
    final mainActivityFile = File(
      'android/app/src/main/kotlin/io/github/yisus/nexo/MainActivity.kt',
    );

    test('MainActivity.kt AUDIO_CHANNEL_ID matches lib/main.dart (v7)', () {
      expect(mainDartFile.existsSync(), isTrue);
      expect(mainActivityFile.existsSync(), isTrue);

      final mainDartSource = mainDartFile.readAsStringSync();
      final mainActivitySource = mainActivityFile.readAsStringSync();

      final mainDartChannelId = _extractMainDartChannelId(mainDartSource);
      final mainActivityChannelId =
          _extractMainActivityChannelId(mainActivitySource);

      expect(
        mainDartChannelId,
        'io.github.yisus.nexo.channel.audio.v7',
        reason: 'Do not migrate the audio player away from v7; that would '
            'orphan existing user notification settings.',
      );
      expect(
        mainActivityChannelId,
        mainDartChannelId,
        reason: 'MainActivity.kt must create and inspect the exact channel '
            'ID used by AudioServiceConfig in lib/main.dart.',
      );
    });

    test(
        'MainActivity.kt uses AUDIO_CHANNEL_ID consistently without other '
        'hardcoded channel IDs', () {
      final mainActivitySource = mainActivityFile.readAsStringSync();
      final channelLiterals = RegExp(
        r'"io\.github\.yisus\.nexo\.channel\.audio\.[^"]+"',
      )
          .allMatches(mainActivitySource)
          .map((m) => m.group(0))
          .toList();

      expect(
        channelLiterals,
        ['"io.github.yisus.nexo.channel.audio.v7"'],
      );
      expect(
        mainActivitySource,
        contains('NotificationChannel(AUDIO_CHANNEL_ID,'),
      );
      expect(
        mainActivitySource,
        contains('getNotificationChannel(AUDIO_CHANNEL_ID)'),
      );
      expect(
        mainActivitySource,
        contains('notification.channelId == AUDIO_CHANNEL_ID'),
      );
      expect(
        mainActivitySource,
        contains('"channelId" to AUDIO_CHANNEL_ID'),
      );
    });
  });
}

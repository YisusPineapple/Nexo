import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/data/sources/lyrics_parser.dart';
import 'package:nexo/domain/entities/lyric_segment.dart';

void main() {
  group('LyricsParser', () {
    test('parses a classic LRC line and strips speaker prefix', () {
      const content = '[00:10.50]v1: Hello world';
      final lines = LyricsParser.parse(content);

      expect(lines.length, 1);
      expect(lines.first.lineTimestamp,
          const Duration(seconds: 10, milliseconds: 500));
      expect(lines.first.segments, [
        const LyricSegment(
          timestamp: Duration(seconds: 10, milliseconds: 500),
          text: 'Hello world',
        ),
      ]);
      expect(lines.first.fullText, 'Hello world');
    });

    test(
        'parses enhanced LRC word-level segments with 3-digit decimals and '
        'speaker prefix', () {
      const content = 'v1: <00:05.123>Hello <00:06.500>world <00:08.000>again';
      final lines = LyricsParser.parse(content);

      expect(lines.length, 1);
      expect(lines.first.lineTimestamp,
          const Duration(seconds: 5, milliseconds: 123));
      expect(lines.first.segments, [
        const LyricSegment(
            timestamp: Duration(seconds: 5, milliseconds: 123), text: 'Hello'),
        const LyricSegment(
            timestamp: Duration(seconds: 6, milliseconds: 500), text: 'world'),
        const LyricSegment(timestamp: Duration(seconds: 8), text: 'again'),
      ]);
      expect(lines.first.fullText, 'Hello world again');
    });

    test('parses CRLF lines and compressed multi-timestamp chorus lines', () {
      const content = '[00:10.00][00:40.00]Chorus line\r\n[00:20.00]Verse\r\n';
      final lines = LyricsParser.parse(content);

      expect(lines.length, 3);
      expect(lines[0].lineTimestamp, const Duration(seconds: 10));
      expect(lines[0].fullText, 'Chorus line');
      expect(lines[1].lineTimestamp, const Duration(seconds: 20));
      expect(lines[1].fullText, 'Verse');
      expect(lines[2].lineTimestamp, const Duration(seconds: 40));
      expect(lines[2].fullText, 'Chorus line');
    });

    test('ignores metadata tags and empty lines', () {
      const content = '''
[ti:Title]

[ar:Artist]
[00:20]Line after metadata

''';
      final lines = LyricsParser.parse(content);
      expect(lines.length, 1);
      expect(lines.first.lineTimestamp, const Duration(seconds: 20));
      expect(lines.first.fullText, 'Line after metadata');
    });

    test('sorts unsorted timestamps', () {
      const content = '[00:30]Last\n[00:10]First\n[00:20]Middle';
      final lines = LyricsParser.parse(content);
      expect(lines.length, 3);
      expect(lines.map((l) => l.lineTimestamp).toList(), [
        const Duration(seconds: 10),
        const Duration(seconds: 20),
        const Duration(seconds: 30),
      ]);
    });

    test('falls back to plain text lines when no timestamps exist', () {
      const content = '[ti:Plain]\r\nLine one\r\nLine two\r\n';
      final lines = LyricsParser.parse(content);

      expect(lines.length, 2);
      expect(lines[0].lineTimestamp, Duration.zero);
      expect(lines[0].text, 'Line one');
      expect(lines[1].text, 'Line two');
    });
  });
}

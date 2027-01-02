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

    test(
        'does not strip legitimate words like male, female, duet, or vox '
        'inside word segments or unlabelled line starts', () {
      const content =
          '[00:10.00]I am <00:10.50>male <00:11.00>and <00:11.50>female '
          '<00:12.00>duet <00:12.50>vox\n'
          '[00:15.00]Male voice sings';
      final lines = LyricsParser.parse(content);

      expect(lines.length, 2);
      expect(lines[0].fullText, 'I am male and female duet vox');
      expect(lines[1].fullText, 'Male voice sings');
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

    test(
        'emits all occurrences with shifted segments on compressed '
        'enhanced LRC chorus lines', () {
      const content = '[00:10.00][01:05.50]<00:10.00>La <00:10.50>la';
      final lines = LyricsParser.parse(content);

      expect(lines.length, 2);
      expect(lines[0].lineTimestamp, const Duration(seconds: 10));
      expect(lines[0].segments, const [
        LyricSegment(timestamp: Duration(seconds: 10), text: 'La'),
        LyricSegment(
            timestamp: Duration(seconds: 10, milliseconds: 500), text: 'la'),
      ]);
      expect(
        lines[1].lineTimestamp,
        const Duration(minutes: 1, seconds: 5, milliseconds: 500),
      );
      expect(lines[1].segments, const [
        LyricSegment(
          timestamp: Duration(minutes: 1, seconds: 5, milliseconds: 500),
          text: 'La',
        ),
        LyricSegment(
          timestamp: Duration(minutes: 1, seconds: 6),
          text: 'la',
        ),
      ]);
    });

    test('applies [offset:...] metadata tag and clamps negative timestamps',
        () {
      const positiveOffset = '[offset:+500]\n[00:00.20]Early\n[00:10.00]Line';
      final shiftedEarlier = LyricsParser.parse(positiveOffset);

      expect(shiftedEarlier.length, 2);
      expect(shiftedEarlier[0].lineTimestamp, Duration.zero);
      expect(
        shiftedEarlier[1].lineTimestamp,
        const Duration(seconds: 9, milliseconds: 500),
      );

      const negativeOffset = '[offset:-500]\n[00:10.00]Delayed';
      final shiftedLater = LyricsParser.parse(negativeOffset);

      expect(shiftedLater.length, 1);
      expect(
        shiftedLater[0].lineTimestamp,
        const Duration(seconds: 10, milliseconds: 500),
      );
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

    test(
        'attaches [ro:...]/[rom:...] tags and merges same-timestamp non-Latin '
        '+ Latin romanization pairs without merging same-script duets', () {
      const content = '''
[00:10.00]こんにちは世界
[00:10.00]Konnichiwa sekai
[00:15.00]사랑해
[rom:Saranghae]
[00:20.00]First English singer
[00:20.00]Second English singer
''';
      final lines = LyricsParser.parse(content);

      expect(lines.length, 4);
      expect(lines[0].fullText, 'こんにちは世界');
      expect(lines[0].romanization, 'Konnichiwa sekai');

      expect(lines[1].fullText, '사랑해');
      expect(lines[1].romanization, 'Saranghae');

      // Same-script duplicate timestamps stay distinct lines.
      expect(lines[2].fullText, 'First English singer');
      expect(lines[2].romanization, isNull);
      expect(lines[3].fullText, 'Second English singer');
      expect(lines[3].romanization, isNull);
    });
  });
}

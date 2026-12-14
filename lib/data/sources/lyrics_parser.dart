import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/lyric_segment.dart';

class LyricsParser {
  const LyricsParser._();

  static final RegExp _timestampRegex = RegExp(
    r'(?:\[|<)(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?(?:\]|>)',
  );

  static final RegExp _metadataRegex = RegExp(
    r'^\[(ti|ar|al|au|by|offset|re|ve|length|kana):',
    caseSensitive: false,
  );

  static final RegExp _speakerPrefixRegex = RegExp(
    r'^(?:\[(?:v\d+|c\d+|male|female|duet|f|m|vox|voice\s*\d*)\]|\b(?:v\d+|c\d+|male|female|duet|vox|voice\s*\d*)\b[:.]?)\s*',
    caseSensitive: false,
  );

  static String _cleanText(String text) {
    return text.replaceFirst(_speakerPrefixRegex, '').trim();
  }

  static List<LyricLine> parse(String content) {
    final lines = <LyricLine>[];
    bool hasTimestamps = false;
    final rawLines = content.split(RegExp(r'\r?\n'));

    for (final rawLine in rawLines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      if (_metadataRegex.hasMatch(trimmed)) {
        continue;
      }

      final matches = _timestampRegex.allMatches(trimmed).toList();
      if (matches.isNotEmpty) {
        hasTimestamps = true;

        // Collect all consecutive leading timestamps on the line (supports
        // compressed LRC chorus lines such as `[00:10.00][01:05.50]Chorus`).
        final leadingTimestamps = <Duration>[_durationFromMatch(matches.first)];
        int firstTextMatchIndex = 0;

        for (var i = 1; i < matches.length; i++) {
          final between =
              trimmed.substring(matches[i - 1].end, matches[i].start).trim();
          if (between.isEmpty) {
            leadingTimestamps.add(_durationFromMatch(matches[i]));
            firstTextMatchIndex = i;
          } else {
            break;
          }
        }

        final trailingMatches = matches.sublist(firstTextMatchIndex + 1);
        final firstAfterLeading = matches[firstTextMatchIndex];

        if (trailingMatches.isEmpty) {
          final rawText = trimmed.substring(firstAfterLeading.end);
          final text = _cleanText(rawText);
          if (text.isNotEmpty) {
            for (final ts in leadingTimestamps) {
              lines.add(LyricLine(
                lineTimestamp: ts,
                segments: [LyricSegment(timestamp: ts, text: text)],
                text: text,
              ));
            }
          }
          continue;
        }

        // Enhanced LRC word/syllable segments after the leading timestamp.
        final baseTimestamp = leadingTimestamps.first;
        final segments = <LyricSegment>[];
        var cursor = firstAfterLeading.end;
        var currentSegmentTimestamp = baseTimestamp;

        for (final match in trailingMatches) {
          final rawTextBefore = trimmed.substring(cursor, match.start);
          final textBefore = _cleanText(rawTextBefore);
          if (textBefore.isNotEmpty) {
            segments.add(LyricSegment(
              timestamp: currentSegmentTimestamp,
              text: textBefore,
            ));
          }
          currentSegmentTimestamp = _durationFromMatch(match);
          cursor = match.end;
        }

        final rawTrailingText = trimmed.substring(cursor);
        final trailingText = _cleanText(rawTrailingText);
        if (trailingText.isNotEmpty) {
          segments.add(LyricSegment(
            timestamp: currentSegmentTimestamp,
            text: trailingText,
          ));
        }

        if (segments.isNotEmpty) {
          lines.add(LyricLine(
            lineTimestamp: baseTimestamp,
            segments: segments,
          ));
        }
      }
    }

    if (!hasTimestamps) {
      for (final rawLine in rawLines) {
        final trimmed = rawLine.trim();
        if (trimmed.isEmpty || _metadataRegex.hasMatch(trimmed)) {
          continue;
        }
        final cleaned = _cleanText(trimmed);
        if (cleaned.isEmpty) {
          continue;
        }
        lines.add(LyricLine(
          lineTimestamp: Duration.zero,
          segments: [LyricSegment(timestamp: Duration.zero, text: cleaned)],
          text: cleaned,
        ));
      }
      return lines;
    }

    lines.sort((a, b) => a.lineTimestamp.compareTo(b.lineTimestamp));
    return lines;
  }

  static Duration _durationFromMatch(Match match) {
    final minutes = int.parse(match.group(1)!);
    final seconds = int.parse(match.group(2)!);
    final millisRaw = match.group(3) ?? '0';
    final millis = int.parse(millisRaw.padRight(3, '0').substring(0, 3));

    return Duration(
      minutes: minutes,
      seconds: seconds,
      milliseconds: millis,
    );
  }
}

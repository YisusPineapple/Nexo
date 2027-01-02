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

  static final RegExp _romanizationTagRegex = RegExp(
    r'^\[(?:ro|rom|roman):\s*(.+?)\s*\]$',
    caseSensitive: false,
  );

  static final RegExp _offsetRegex = RegExp(
    r'^\[offset:\s*([+-]?\d+)\s*\]$',
    caseSensitive: false,
  );

  static final RegExp _speakerPrefixRegex = RegExp(
    r'^(?:\[(?:v\d+|c\d+|male|female|duet|f|m|vox|voice\s*\d*)\]|\b(?:v\d+|c\d+|male|female|duet|vox|voice\s*\d*)\b[:.])\s*',
    caseSensitive: false,
  );

  /// Matches Cyrillic, Greek, Hebrew, Arabic, Devanagari, Thai, Hangul,
  /// Hiragana, Katakana, and CJK Unified scripts.
  static final RegExp _nonLatinScriptRegex = RegExp(
    r'[\u0370-\u03FF\u0400-\u04FF\u0590-\u06FF\u0900-\u097F\u0E00-\u0E7F\u1100-\u11FF\u3040-\u30FF\u3130-\u318F\u3400-\u9FFF\uAC00-\uD7AF]',
  );

  static final RegExp _latinLetterRegex = RegExp(r'[A-Za-z]');

  static String _stripSpeakerPrefix(String text) {
    return text.replaceFirst(_speakerPrefixRegex, '').trim();
  }

  static String _cleanSegmentText(String text) {
    return text.trim();
  }

  static Duration _applyOffset(Duration ts, int offsetMs) {
    if (offsetMs == 0) {
      return ts;
    }
    final adjusted = ts - Duration(milliseconds: offsetMs);
    return adjusted.isNegative ? Duration.zero : adjusted;
  }

  static bool _shouldPairAsRomanization(LyricLine original, LyricLine next) {
    if (original.romanization != null) {
      return false;
    }
    if (original.lineTimestamp != next.lineTimestamp) {
      return false;
    }
    final origText = original.fullText.trim();
    final nextText = next.fullText.trim();
    if (origText.isEmpty || nextText.isEmpty) {
      return false;
    }
    final origHasNonLatin = _nonLatinScriptRegex.hasMatch(origText);
    final nextHasNonLatin = _nonLatinScriptRegex.hasMatch(nextText);
    final nextHasLatin = _latinLetterRegex.hasMatch(nextText);
    return origHasNonLatin && !nextHasNonLatin && nextHasLatin;
  }

  static List<LyricLine> parse(String content) {
    final indexedLines = <(int order, LyricLine line)>[];
    var orderCounter = 0;
    bool hasTimestamps = false;
    var fileOffsetMs = 0;
    final rawLines = content.split(RegExp(r'\r?\n'));

    for (final rawLine in rawLines) {
      final trimmed = rawLine.trim();
      final offsetMatch = _offsetRegex.firstMatch(trimmed);
      if (offsetMatch != null) {
        fileOffsetMs = int.tryParse(offsetMatch.group(1)!) ?? 0;
      }
    }

    for (final rawLine in rawLines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) {
        continue;
      }

      final romanMatch = _romanizationTagRegex.firstMatch(trimmed);
      if (romanMatch != null) {
        final romText = romanMatch.group(1)!.trim();
        if (romText.isNotEmpty && indexedLines.isNotEmpty) {
          final last = indexedLines.last;
          indexedLines[indexedLines.length - 1] = (
            last.$1,
            last.$2.copyWithRomanization(romText),
          );
        }
        continue;
      }

      if (_metadataRegex.hasMatch(trimmed)) {
        continue;
      }

      final matches = _timestampRegex.allMatches(trimmed).toList();
      if (matches.isNotEmpty) {
        hasTimestamps = true;

        final leadingTimestamps = <Duration>[_durationFromMatch(matches.first)];
        int firstTextMatchIndex = 0;

        if ((matches.first.group(0) ?? '').startsWith('[')) {
          for (var i = 1; i < matches.length; i++) {
            final matchText = matches[i].group(0) ?? '';
            if (!matchText.startsWith('[')) {
              break;
            }
            final between =
                trimmed.substring(matches[i - 1].end, matches[i].start).trim();
            if (between.isEmpty) {
              leadingTimestamps.add(_durationFromMatch(matches[i]));
              firstTextMatchIndex = i;
            } else {
              break;
            }
          }
        }

        final trailingMatches = matches.sublist(firstTextMatchIndex + 1);
        final firstAfterLeading = matches[firstTextMatchIndex];

        if (trailingMatches.isEmpty) {
          final rawText = trimmed.substring(firstAfterLeading.end);
          final text = _stripSpeakerPrefix(rawText);
          if (text.isNotEmpty) {
            for (final ts in leadingTimestamps) {
              final adjustedTs = _applyOffset(ts, fileOffsetMs);
              indexedLines.add((
                orderCounter++,
                LyricLine(
                  lineTimestamp: adjustedTs,
                  segments: [LyricSegment(timestamp: adjustedTs, text: text)],
                  text: text,
                ),
              ));
            }
          }
          continue;
        }

        final baseTimestamp = leadingTimestamps.first;
        final segments = <LyricSegment>[];
        var cursor = firstAfterLeading.end;
        var currentSegmentTimestamp = baseTimestamp;
        final canStripLeadingSpeaker =
            (firstAfterLeading.group(0) ?? '').startsWith('[');
        var isFirstTextChunk = true;

        for (final match in trailingMatches) {
          final rawTextBefore = trimmed.substring(cursor, match.start);
          final textBefore = (isFirstTextChunk && canStripLeadingSpeaker)
              ? _stripSpeakerPrefix(rawTextBefore)
              : _cleanSegmentText(rawTextBefore);
          isFirstTextChunk = false;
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
        final trailingText = _cleanSegmentText(rawTrailingText);
        if (trailingText.isNotEmpty) {
          segments.add(LyricSegment(
            timestamp: currentSegmentTimestamp,
            text: trailingText,
          ));
        }

        if (segments.isNotEmpty) {
          for (final ts in leadingTimestamps) {
            final shift = ts - baseTimestamp;
            final shiftedSegments = <LyricSegment>[
              for (final seg in segments)
                LyricSegment(
                  timestamp: _applyOffset(seg.timestamp + shift, fileOffsetMs),
                  text: seg.text,
                ),
            ];
            indexedLines.add((
              orderCounter++,
              LyricLine(
                lineTimestamp: _applyOffset(ts, fileOffsetMs),
                segments: shiftedSegments,
              ),
            ));
          }
        }
      }
    }

    if (!hasTimestamps) {
      final plainLines = <LyricLine>[];
      for (final rawLine in rawLines) {
        final trimmed = rawLine.trim();
        if (trimmed.isEmpty) {
          continue;
        }
        final romanMatch = _romanizationTagRegex.firstMatch(trimmed);
        if (romanMatch != null) {
          final romText = romanMatch.group(1)!.trim();
          if (romText.isNotEmpty && plainLines.isNotEmpty) {
            plainLines[plainLines.length - 1] =
                plainLines.last.copyWithRomanization(romText);
          }
          continue;
        }
        if (_metadataRegex.hasMatch(trimmed)) {
          continue;
        }
        final cleaned = _stripSpeakerPrefix(trimmed);
        if (cleaned.isEmpty) {
          continue;
        }
        plainLines.add(LyricLine(
          lineTimestamp: Duration.zero,
          segments: [LyricSegment(timestamp: Duration.zero, text: cleaned)],
          text: cleaned,
        ));
      }
      return plainLines;
    }

    indexedLines.sort((a, b) {
      final tsCmp = a.$2.lineTimestamp.compareTo(b.$2.lineTimestamp);
      if (tsCmp != 0) {
        return tsCmp;
      }
      return a.$1.compareTo(b.$1);
    });

    final merged = <LyricLine>[];
    for (final entry in indexedLines) {
      final line = entry.$2;
      if (merged.isNotEmpty && _shouldPairAsRomanization(merged.last, line)) {
        merged[merged.length - 1] =
            merged.last.copyWithRomanization(line.fullText);
      } else {
        merged.add(line);
      }
    }
    return merged;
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

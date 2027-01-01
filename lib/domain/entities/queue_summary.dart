import '../value_objects/queue_id.dart';
import 'playback_queue.dart';
import 'queue_source.dart';
import 'repeat_mode.dart';

/// Lightweight metadata-only representation of a persisted playback queue.
///
/// Used by the multi-queue tab strip and queue lifecycle use cases so the app
/// never hydrates full `Song` lists for inactive queues into RAM.
final class QueueSummary {
  const QueueSummary({
    required this.id,
    required this.source,
    required this.currentIndex,
    required this.repeatMode,
    required this.shuffleEnabled,
    required this.position,
    required this.songCount,
    this.name,
    this.isLocked = false,
    this.allowDuplicates = true,
    this.albumStraightThrough = false,
    this.autoplayEnabled = false,
    this.transitionRule = QueueTransitionRule.inheritGlobal,
  });

  final QueueId id;
  final QueueSource source;
  final int currentIndex;
  final RepeatMode repeatMode;
  final bool shuffleEnabled;
  final Duration position;
  final int songCount;
  final String? name;
  final bool isLocked;
  final bool allowDuplicates;
  final bool albumStraightThrough;
  final bool autoplayEnabled;
  final QueueTransitionRule transitionRule;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QueueSummary &&
          other.id == id &&
          other.source == source &&
          other.currentIndex == currentIndex &&
          other.repeatMode == repeatMode &&
          other.shuffleEnabled == shuffleEnabled &&
          other.position == position &&
          other.songCount == songCount &&
          other.name == name &&
          other.isLocked == isLocked &&
          other.allowDuplicates == allowDuplicates &&
          other.albumStraightThrough == albumStraightThrough &&
          other.autoplayEnabled == autoplayEnabled &&
          other.transitionRule == transitionRule);

  @override
  int get hashCode => Object.hash(
        id,
        source,
        currentIndex,
        repeatMode,
        shuffleEnabled,
        position,
        songCount,
        name,
        isLocked,
        allowDuplicates,
        albumStraightThrough,
        autoplayEnabled,
        transitionRule,
      );
}

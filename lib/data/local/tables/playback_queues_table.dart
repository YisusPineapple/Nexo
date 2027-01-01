import 'package:drift/drift.dart';

import '../converters/queue_source_converter.dart';
import '../converters/queue_transition_rule_converter.dart';
import '../converters/repeat_mode_converter.dart';

@DataClassName('PlaybackQueueRow')
class PlaybackQueues extends Table {
  TextColumn get id => text()();

  IntColumn get currentIndex => integer()();

  TextColumn get repeatMode => text().map(const RepeatModeConverter())();
  TextColumn get source => text().map(const QueueSourceConverter())();
  BoolColumn get shuffleEnabled =>
      boolean().withDefault(const Constant(false))();

  IntColumn get preShuffleCurrentIndex => integer().nullable()();

  IntColumn get positionMs => integer().withDefault(const Constant(0))();

  TextColumn get name => text().nullable()();

  BoolColumn get isLocked => boolean().withDefault(const Constant(false))();

  BoolColumn get allowDuplicates =>
      boolean().withDefault(const Constant(true))();

  BoolColumn get albumStraightThrough =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get autoplayEnabled =>
      boolean().withDefault(const Constant(false))();

  TextColumn get transitionRule => text()
      .map(const QueueTransitionRuleConverter())
      .withDefault(const Constant('inheritGlobal'))();

  @override
  Set<Column> get primaryKey => {id};
}

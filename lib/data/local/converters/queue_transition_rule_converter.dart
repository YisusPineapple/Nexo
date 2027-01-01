import 'package:drift/drift.dart';

import '../../../domain/entities/playback_queue.dart';

class QueueTransitionRuleConverter
    extends TypeConverter<QueueTransitionRule, String> {
  const QueueTransitionRuleConverter();

  @override
  QueueTransitionRule fromSql(String fromDb) {
    for (final value in QueueTransitionRule.values) {
      if (value.name == fromDb) {
        return value;
      }
    }
    return QueueTransitionRule.inheritGlobal;
  }

  @override
  String toSql(QueueTransitionRule value) => value.name;
}

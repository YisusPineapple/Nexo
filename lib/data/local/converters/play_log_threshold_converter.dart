import 'package:drift/drift.dart';

import '../../../domain/entities/app_preferences.dart';

class PlayLogThresholdConverter
    extends TypeConverter<PlayLogThreshold, String> {
  const PlayLogThresholdConverter();

  @override
  PlayLogThreshold fromSql(String fromDb) =>
      PlayLogThreshold.values.byName(fromDb);

  @override
  String toSql(PlayLogThreshold value) => value.name;
}

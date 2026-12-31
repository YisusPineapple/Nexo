import 'package:drift/drift.dart';

import '../../../domain/entities/replay_gain_config.dart';

class ReplayGainModeConverter extends TypeConverter<ReplayGainMode, String> {
  const ReplayGainModeConverter();

  @override
  ReplayGainMode fromSql(String fromDb) {
    return ReplayGainMode.values.firstWhere(
      (mode) => mode.name == fromDb,
      orElse: () => ReplayGainMode.track,
    );
  }

  @override
  String toSql(ReplayGainMode value) => value.name;
}

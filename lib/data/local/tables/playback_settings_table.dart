import 'package:drift/drift.dart';

import '../converters/crossfade_mode_converter.dart';
import '../converters/replay_gain_mode_converter.dart';

@DataClassName('PlaybackSettingsRow')
class PlaybackSettingsTable extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();

  TextColumn get crossfadeMode => text().map(const CrossfadeModeConverter())();
  IntColumn get crossfadeDurationMs => integer()();

  /// Stores whether the user selected Auto or Manual duration.
  BoolColumn get isAutoDuration =>
      boolean().withDefault(const Constant(false))();

  IntColumn get speedHundredths => integer()();
  BoolColumn get pitchCorrectionEnabled => boolean()();

  /// Schema-26 ReplayGain & volume options.
  TextColumn get replayGainMode => text()
      .map(const ReplayGainModeConverter())
      .withDefault(const Constant('track'))();
  RealColumn get replayGainPreAmpDb =>
      real().withDefault(const Constant(0.0))();
  BoolColumn get replayGainPreventClipping =>
      boolean().withDefault(const Constant(true))();
  RealColumn get volume => real().withDefault(const Constant(1.0))();
  BoolColumn get fineVolumeControl =>
      boolean().withDefault(const Constant(false))();
  IntColumn get loudVolumeWarningPercent =>
      integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

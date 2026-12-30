import 'package:drift/drift.dart';
import '../converters/app_theme_mode_converter.dart';
import '../converters/lyrics_alignment_converter.dart';
import '../converters/lyrics_font_size_converter.dart';
import '../converters/notification_action_converter.dart';
import '../converters/performance_profile_converter.dart';
import '../converters/play_log_threshold_converter.dart';

@DataClassName('AppPreferencesRow')
class AppPreferencesTable extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();

  BoolColumn get isOnboardingCompleted =>
      boolean().withDefault(const Constant(false))();
  TextColumn get performanceProfile =>
      text().map(const PerformanceProfileConverter())();
  TextColumn get themeMode => text().map(const AppThemeModeConverter())();
  TextColumn get lyricsAlignment => text()
      .map(const LyricsAlignmentConverter())
      .withDefault(const Constant('center'))();
  TextColumn get lyricsFontSize => text()
      .map(const LyricsFontSizeConverter())
      .withDefault(const Constant('medium'))();
  BoolColumn get lyricsBlurEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get lyricsHighlightWords =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get useSystemFont =>
      boolean().withDefault(const Constant(false))();

  /// Legacy schema-19 column kept for backwards-safe migration.
  TextColumn get playLogThreshold => text()
      .map(const PlayLogThresholdConverter())
      .withDefault(const Constant('quarter'))();

  /// Percentage (1..100) of track duration to log a play (`100` = completion).
  IntColumn get playLogThresholdPercent =>
      integer().withDefault(const Constant(25))();

  /// Legacy schema-20 column kept for backwards-safe migration.
  IntColumn get playLogMaxCapMinutes =>
      integer().withDefault(const Constant(4))();

  /// Max seconds cap (0..300 in 15s steps) for long tracks (`0` = no cap).
  IntColumn get playLogMaxCapSeconds =>
      integer().withDefault(const Constant(60))();

  /// Legacy schema-23 boolean columns kept for backwards-safe migration.
  BoolColumn get notificationShowLike =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get notificationShowDislike =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get notificationShowShuffle =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get notificationShowRepeat =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get notificationShowClose =>
      boolean().withDefault(const Constant(false))();

  /// Schema-24 explicit outer notification action slots (Android 13+ 5-slot cap).
  TextColumn get notificationLeftAction => text()
      .map(const NotificationActionConverter())
      .withDefault(const Constant('like'))();
  TextColumn get notificationRightAction => text()
      .map(const NotificationActionConverter())
      .withDefault(const Constant('repeat'))();

  BoolColumn get stopOnTaskRemoved =>
      boolean().withDefault(const Constant(false))();

  /// Schema-25 desktop close-to-tray preference (default true).
  BoolColumn get minimizeToTrayOnClose =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

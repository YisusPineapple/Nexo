import 'package:drift/drift.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/result.dart';
import '../../../domain/entities/app_preferences.dart';
import '../app_database.dart';

class AppPreferencesMapper {
  const AppPreferencesMapper();

  Result<AppPreferences, Failure> toEntity(AppPreferencesRow row) {
    return AppPreferences.create(
      isOnboardingCompleted: row.isOnboardingCompleted,
      performanceProfile: row.performanceProfile,
      themeMode: row.themeMode,
      lyricsAlignment: row.lyricsAlignment,
      lyricsFontSize: row.lyricsFontSize,
      lyricsBlurEnabled: row.lyricsBlurEnabled,
      lyricsHighlightWords: row.lyricsHighlightWords,
      useSystemFont: row.useSystemFont,
      playLogThresholdPercent: row.playLogThresholdPercent,
      playLogMaxCapSeconds: row.playLogMaxCapSeconds,
      notificationShowLike: row.notificationShowLike,
      notificationShowDislike: row.notificationShowDislike,
      notificationShowShuffle: row.notificationShowShuffle,
      notificationShowRepeat: row.notificationShowRepeat,
      notificationShowClose: row.notificationShowClose,
      stopOnTaskRemoved: row.stopOnTaskRemoved,
    );
  }

  AppPreferencesTableCompanion toCompanion(AppPreferences entity) {
    return AppPreferencesTableCompanion.insert(
      id: const Value(0),
      isOnboardingCompleted: Value(entity.isOnboardingCompleted),
      performanceProfile: entity.performanceProfile,
      themeMode: entity.themeMode,
      lyricsAlignment: Value(entity.lyricsAlignment),
      lyricsFontSize: Value(entity.lyricsFontSize),
      lyricsBlurEnabled: Value(entity.lyricsBlurEnabled),
      lyricsHighlightWords: Value(entity.lyricsHighlightWords),
      useSystemFont: Value(entity.useSystemFont),
      playLogThresholdPercent: Value(entity.playLogThresholdPercent),
      playLogMaxCapSeconds: Value(entity.playLogMaxCapSeconds),
      notificationShowLike: Value(entity.notificationShowLike),
      notificationShowDislike: Value(entity.notificationShowDislike),
      notificationShowShuffle: Value(entity.notificationShowShuffle),
      notificationShowRepeat: Value(entity.notificationShowRepeat),
      notificationShowClose: Value(entity.notificationShowClose),
      stopOnTaskRemoved: Value(entity.stopOnTaskRemoved),
    );
  }
}

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';

enum PerformanceProfile {
  vivo,
  balanced,
  eco,
  custom,
}

enum AppThemeMode {
  light,
  dark,
  system,
}

enum LyricsAlignment {
  left,
  center,
  right,
  justify,
}

enum LyricsFontSize {
  small,
  medium,
  large,
  extraLarge,
}

/// Legacy schema-19 enum kept solely for Drift column compatibility.
/// Active configuration uses [AppPreferences.playLogThresholdPercent] and
/// [AppPreferences.playLogMaxCapMinutes].
enum PlayLogThreshold {
  quarter,
  half,
  completion,
}

final class AppPreferences {
  const AppPreferences._({
    required this.isOnboardingCompleted,
    required this.performanceProfile,
    required this.themeMode,
    required this.lyricsAlignment,
    required this.lyricsFontSize,
    required this.lyricsBlurEnabled,
    required this.lyricsHighlightWords,
    required this.useSystemFont,
    required this.playLogThresholdPercent,
    required this.playLogMaxCapMinutes,
  });

  static const int minPlayLogThresholdPercent = 1;
  static const int maxPlayLogThresholdPercent = 100;
  static const int defaultPlayLogThresholdPercent = 25;

  static const int minPlayLogMaxCapMinutes = 0; // 0 disables the cap.
  static const int maxPlayLogMaxCapMinutes = 15;
  static const int defaultPlayLogMaxCapMinutes = 4;

  final bool isOnboardingCompleted;
  final PerformanceProfile performanceProfile;
  final AppThemeMode themeMode;
  final LyricsAlignment lyricsAlignment;
  final LyricsFontSize lyricsFontSize;
  final bool lyricsBlurEnabled;
  final bool lyricsHighlightWords;
  final bool useSystemFont;

  /// Percentage of track duration required before recording a play in offline
  /// history (1..100). `100` records only on natural completion.
  final int playLogThresholdPercent;

  /// Maximum listening cap in minutes for long tracks (0..15). `0` disables
  /// the cap and uses [playLogThresholdPercent] strictly.
  final int playLogMaxCapMinutes;

  static const AppPreferences defaults = AppPreferences._(
    isOnboardingCompleted: false,
    performanceProfile: PerformanceProfile.balanced,
    themeMode: AppThemeMode.system,
    lyricsAlignment: LyricsAlignment.center,
    lyricsFontSize: LyricsFontSize.medium,
    lyricsBlurEnabled: true,
    lyricsHighlightWords: true,
    useSystemFont: false,
    playLogThresholdPercent: defaultPlayLogThresholdPercent,
    playLogMaxCapMinutes: defaultPlayLogMaxCapMinutes,
  );

  static Result<AppPreferences, Failure> create({
    required bool isOnboardingCompleted,
    required PerformanceProfile performanceProfile,
    required AppThemeMode themeMode,
    LyricsAlignment lyricsAlignment = LyricsAlignment.center,
    LyricsFontSize lyricsFontSize = LyricsFontSize.medium,
    bool lyricsBlurEnabled = true,
    bool lyricsHighlightWords = true,
    bool useSystemFont = false,
    int playLogThresholdPercent = defaultPlayLogThresholdPercent,
    int playLogMaxCapMinutes = defaultPlayLogMaxCapMinutes,
  }) {
    return Ok(AppPreferences._(
      isOnboardingCompleted: isOnboardingCompleted,
      performanceProfile: performanceProfile,
      themeMode: themeMode,
      lyricsAlignment: lyricsAlignment,
      lyricsFontSize: lyricsFontSize,
      lyricsBlurEnabled: lyricsBlurEnabled,
      lyricsHighlightWords: lyricsHighlightWords,
      useSystemFont: useSystemFont,
      playLogThresholdPercent: playLogThresholdPercent.clamp(
        minPlayLogThresholdPercent,
        maxPlayLogThresholdPercent,
      ),
      playLogMaxCapMinutes: playLogMaxCapMinutes.clamp(
        minPlayLogMaxCapMinutes,
        maxPlayLogMaxCapMinutes,
      ),
    ));
  }

  AppPreferences copyWith({
    bool? isOnboardingCompleted,
    PerformanceProfile? performanceProfile,
    AppThemeMode? themeMode,
    LyricsAlignment? lyricsAlignment,
    LyricsFontSize? lyricsFontSize,
    bool? lyricsBlurEnabled,
    bool? lyricsHighlightWords,
    bool? useSystemFont,
    int? playLogThresholdPercent,
    int? playLogMaxCapMinutes,
  }) {
    return AppPreferences._(
      isOnboardingCompleted:
          isOnboardingCompleted ?? this.isOnboardingCompleted,
      performanceProfile: performanceProfile ?? this.performanceProfile,
      themeMode: themeMode ?? this.themeMode,
      lyricsAlignment: lyricsAlignment ?? this.lyricsAlignment,
      lyricsFontSize: lyricsFontSize ?? this.lyricsFontSize,
      lyricsBlurEnabled: lyricsBlurEnabled ?? this.lyricsBlurEnabled,
      lyricsHighlightWords: lyricsHighlightWords ?? this.lyricsHighlightWords,
      useSystemFont: useSystemFont ?? this.useSystemFont,
      playLogThresholdPercent:
          (playLogThresholdPercent ?? this.playLogThresholdPercent).clamp(
        minPlayLogThresholdPercent,
        maxPlayLogThresholdPercent,
      ),
      playLogMaxCapMinutes: (playLogMaxCapMinutes ?? this.playLogMaxCapMinutes)
          .clamp(minPlayLogMaxCapMinutes, maxPlayLogMaxCapMinutes),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppPreferences &&
          other.isOnboardingCompleted == isOnboardingCompleted &&
          other.performanceProfile == performanceProfile &&
          other.themeMode == themeMode &&
          other.lyricsAlignment == lyricsAlignment &&
          other.lyricsFontSize == lyricsFontSize &&
          other.lyricsBlurEnabled == lyricsBlurEnabled &&
          other.lyricsHighlightWords == lyricsHighlightWords &&
          other.useSystemFont == useSystemFont &&
          other.playLogThresholdPercent == playLogThresholdPercent &&
          other.playLogMaxCapMinutes == playLogMaxCapMinutes);

  @override
  int get hashCode => Object.hash(
        isOnboardingCompleted,
        performanceProfile,
        themeMode,
        lyricsAlignment,
        lyricsFontSize,
        lyricsBlurEnabled,
        lyricsHighlightWords,
        useSystemFont,
        playLogThresholdPercent,
        playLogMaxCapMinutes,
      );
}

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

/// Offline listening threshold used to record a song play in For You history.
///
/// Tracks shorter than 30 seconds are only recorded on natural completion
/// so rapid skipping through intros or interludes does not skew history.
enum PlayLogThreshold {
  /// Record after listening to 25% of the track duration.
  quarter,

  /// Record after listening to 50% of the track duration or 4 minutes,
  /// whichever comes first.
  half,

  /// Record only when the track finishes playing naturally.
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
    required this.playLogThreshold,
  });

  final bool isOnboardingCompleted;
  final PerformanceProfile performanceProfile;
  final AppThemeMode themeMode;
  final LyricsAlignment lyricsAlignment;
  final LyricsFontSize lyricsFontSize;
  final bool lyricsBlurEnabled;
  final bool lyricsHighlightWords;
  final bool useSystemFont;
  final PlayLogThreshold playLogThreshold;

  static const AppPreferences defaults = AppPreferences._(
    isOnboardingCompleted: false,
    performanceProfile: PerformanceProfile.balanced,
    themeMode: AppThemeMode.system,
    lyricsAlignment: LyricsAlignment.center,
    lyricsFontSize: LyricsFontSize.medium,
    lyricsBlurEnabled: true,
    lyricsHighlightWords: true,
    useSystemFont: false,
    playLogThreshold: PlayLogThreshold.quarter,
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
    PlayLogThreshold playLogThreshold = PlayLogThreshold.quarter,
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
      playLogThreshold: playLogThreshold,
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
    PlayLogThreshold? playLogThreshold,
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
      playLogThreshold: playLogThreshold ?? this.playLogThreshold,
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
          other.playLogThreshold == playLogThreshold);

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
        playLogThreshold,
      );
}

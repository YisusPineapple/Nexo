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
/// [AppPreferences.playLogMaxCapSeconds].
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
    required this.playLogMaxCapSeconds,
    required this.notificationShowLike,
    required this.notificationShowDislike,
    required this.notificationShowShuffle,
    required this.notificationShowRepeat,
    required this.notificationShowClose,
    required this.stopOnTaskRemoved,
  });

  static const int minPlayLogThresholdPercent = 1;
  static const int maxPlayLogThresholdPercent = 100;
  static const int defaultPlayLogThresholdPercent = 25;

  static const int minPlayLogMaxCapSeconds = 0; // 0 disables the cap.
  static const int maxPlayLogMaxCapSeconds = 300;
  static const int defaultPlayLogMaxCapSeconds = 60;
  static const int playLogMaxCapSecondsStep = 15;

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

  /// Maximum listening cap in seconds for long tracks (0..300, 15s steps).
  /// `0` disables the cap and uses [playLogThresholdPercent] strictly.
  final int playLogMaxCapSeconds;

  /// Android notification custom controls and background lifecycle policy.
  final bool notificationShowLike;
  final bool notificationShowDislike;
  final bool notificationShowShuffle;
  final bool notificationShowRepeat;
  final bool notificationShowClose;
  final bool stopOnTaskRemoved;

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
    playLogMaxCapSeconds: defaultPlayLogMaxCapSeconds,
    notificationShowLike: true,
    notificationShowDislike: false,
    notificationShowShuffle: false,
    notificationShowRepeat: true,
    notificationShowClose: false,
    stopOnTaskRemoved: false,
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
    int playLogMaxCapSeconds = defaultPlayLogMaxCapSeconds,
    bool notificationShowLike = true,
    bool notificationShowDislike = false,
    bool notificationShowShuffle = false,
    bool notificationShowRepeat = true,
    bool notificationShowClose = false,
    bool stopOnTaskRemoved = false,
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
      playLogMaxCapSeconds: playLogMaxCapSeconds.clamp(
        minPlayLogMaxCapSeconds,
        maxPlayLogMaxCapSeconds,
      ),
      notificationShowLike: notificationShowLike,
      notificationShowDislike: notificationShowDislike,
      notificationShowShuffle: notificationShowShuffle,
      notificationShowRepeat: notificationShowRepeat,
      notificationShowClose: notificationShowClose,
      stopOnTaskRemoved: stopOnTaskRemoved,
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
    int? playLogMaxCapSeconds,
    bool? notificationShowLike,
    bool? notificationShowDislike,
    bool? notificationShowShuffle,
    bool? notificationShowRepeat,
    bool? notificationShowClose,
    bool? stopOnTaskRemoved,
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
      playLogMaxCapSeconds: (playLogMaxCapSeconds ?? this.playLogMaxCapSeconds)
          .clamp(minPlayLogMaxCapSeconds, maxPlayLogMaxCapSeconds),
      notificationShowLike: notificationShowLike ?? this.notificationShowLike,
      notificationShowDislike:
          notificationShowDislike ?? this.notificationShowDislike,
      notificationShowShuffle:
          notificationShowShuffle ?? this.notificationShowShuffle,
      notificationShowRepeat:
          notificationShowRepeat ?? this.notificationShowRepeat,
      notificationShowClose:
          notificationShowClose ?? this.notificationShowClose,
      stopOnTaskRemoved: stopOnTaskRemoved ?? this.stopOnTaskRemoved,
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
          other.playLogMaxCapSeconds == playLogMaxCapSeconds &&
          other.notificationShowLike == notificationShowLike &&
          other.notificationShowDislike == notificationShowDislike &&
          other.notificationShowShuffle == notificationShowShuffle &&
          other.notificationShowRepeat == notificationShowRepeat &&
          other.notificationShowClose == notificationShowClose &&
          other.stopOnTaskRemoved == stopOnTaskRemoved);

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
        playLogMaxCapSeconds,
        notificationShowLike,
        notificationShowDislike,
        notificationShowShuffle,
        notificationShowRepeat,
        notificationShowClose,
        stopOnTaskRemoved,
      );
}

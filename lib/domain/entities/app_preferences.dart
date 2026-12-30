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

/// Configurable outer action slots for Android media notifications.
/// Android 13+ renders a fixed 5-slot MediaStyle bar:
/// `[left] [previous] [play/pause] [next] [right]`.
enum NotificationAction {
  none,
  like,
  dislike,
  shuffle,
  repeat,
  close,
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
    required this.notificationLeftAction,
    required this.notificationRightAction,
    required this.stopOnTaskRemoved,
    required this.minimizeToTrayOnClose,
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

  /// Android notification outer slots and background task-removal policy.
  final NotificationAction notificationLeftAction;
  final NotificationAction notificationRightAction;
  final bool stopOnTaskRemoved;

  /// Desktop (Linux/Windows) close-button behavior: hide to system tray when
  /// enabled and a tray is available; quit when disabled.
  final bool minimizeToTrayOnClose;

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
    notificationLeftAction: NotificationAction.like,
    notificationRightAction: NotificationAction.repeat,
    stopOnTaskRemoved: false,
    minimizeToTrayOnClose: true,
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
    NotificationAction notificationLeftAction = NotificationAction.like,
    NotificationAction notificationRightAction = NotificationAction.repeat,
    bool stopOnTaskRemoved = false,
    bool minimizeToTrayOnClose = true,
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
      notificationLeftAction: notificationLeftAction,
      notificationRightAction: notificationRightAction,
      stopOnTaskRemoved: stopOnTaskRemoved,
      minimizeToTrayOnClose: minimizeToTrayOnClose,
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
    NotificationAction? notificationLeftAction,
    NotificationAction? notificationRightAction,
    bool? stopOnTaskRemoved,
    bool? minimizeToTrayOnClose,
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
      notificationLeftAction:
          notificationLeftAction ?? this.notificationLeftAction,
      notificationRightAction:
          notificationRightAction ?? this.notificationRightAction,
      stopOnTaskRemoved: stopOnTaskRemoved ?? this.stopOnTaskRemoved,
      minimizeToTrayOnClose:
          minimizeToTrayOnClose ?? this.minimizeToTrayOnClose,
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
          other.notificationLeftAction == notificationLeftAction &&
          other.notificationRightAction == notificationRightAction &&
          other.stopOnTaskRemoved == stopOnTaskRemoved &&
          other.minimizeToTrayOnClose == minimizeToTrayOnClose);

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
        notificationLeftAction,
        notificationRightAction,
        stopOnTaskRemoved,
        minimizeToTrayOnClose,
      );
}

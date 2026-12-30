import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/app_preferences.dart';
import 'repository_providers.dart';

final appPreferencesProvider =
    NotifierProvider<AppPreferencesNotifier, AppPreferences>(
  AppPreferencesNotifier.new,
);

class AppPreferencesNotifier extends Notifier<AppPreferences> {
  AppPreferencesNotifier([this._initialPrefs]);
  final AppPreferences? _initialPrefs;

  @override
  AppPreferences build() {
    if (_initialPrefs != null) {
      return _initialPrefs;
    }
    return AppPreferences.defaults;
  }

  Future<void> updateProfile(PerformanceProfile profile) async {
    final updated = state.copyWith(performanceProfile: profile);
    await _save(updated);
  }

  Future<void> updateTheme(AppThemeMode theme) async {
    final updated = state.copyWith(themeMode: theme);
    await _save(updated);
  }

  Future<void> updateLyricsAlignment(LyricsAlignment alignment) async {
    final updated = state.copyWith(lyricsAlignment: alignment);
    await _save(updated);
  }

  Future<void> updateLyricsFontSize(LyricsFontSize size) async {
    final updated = state.copyWith(lyricsFontSize: size);
    await _save(updated);
  }

  Future<void> toggleLyricsBlur(bool enabled) async {
    final updated = state.copyWith(lyricsBlurEnabled: enabled);
    await _save(updated);
  }

  Future<void> toggleLyricsHighlightWords(bool enabled) async {
    final updated = state.copyWith(lyricsHighlightWords: enabled);
    await _save(updated);
  }

  Future<void> toggleSystemFont(bool enabled) async {
    final updated = state.copyWith(useSystemFont: enabled);
    await _save(updated);
  }

  Future<void> updatePlayLogThresholdPercent(int percent) async {
    final updated = state.copyWith(playLogThresholdPercent: percent);
    await _save(updated);
  }

  Future<void> updatePlayLogMaxCapSeconds(int seconds) async {
    final updated = state.copyWith(playLogMaxCapSeconds: seconds);
    await _save(updated);
  }

  Future<void> updateNotificationLeftAction(NotificationAction action) async {
    var right = state.notificationRightAction;
    if (action != NotificationAction.none && action == right) {
      right = state.notificationLeftAction;
    }
    final updated = state.copyWith(
      notificationLeftAction: action,
      notificationRightAction: right,
    );
    await _save(updated);
  }

  Future<void> updateNotificationRightAction(NotificationAction action) async {
    var left = state.notificationLeftAction;
    if (action != NotificationAction.none && action == left) {
      left = state.notificationRightAction;
    }
    final updated = state.copyWith(
      notificationLeftAction: left,
      notificationRightAction: action,
    );
    await _save(updated);
  }

  Future<void> toggleStopOnTaskRemoved(bool enabled) async {
    final updated = state.copyWith(stopOnTaskRemoved: enabled);
    await _save(updated);
  }

  Future<void> toggleMinimizeToTrayOnClose(bool enabled) async {
    final updated = state.copyWith(minimizeToTrayOnClose: enabled);
    await _save(updated);
  }

  Future<void> completeOnboarding() async {
    final updated = state.copyWith(isOnboardingCompleted: true);
    await _save(updated);
  }

  Future<void> _save(AppPreferences prefs) async {
    state = prefs;
    await ref.read(appPreferencesRepositoryProvider).savePreferences(prefs);
  }
}

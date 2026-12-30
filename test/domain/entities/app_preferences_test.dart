import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/domain/entities/app_preferences.dart';

void main() {
  group('AppPreferences', () {
    test('defaults include expected notification and desktop tray values', () {
      const defaults = AppPreferences.defaults;
      expect(defaults.notificationLeftAction, NotificationAction.like);
      expect(defaults.notificationRightAction, NotificationAction.repeat);
      expect(defaults.stopOnTaskRemoved, isFalse);
      expect(defaults.minimizeToTrayOnClose, isTrue);
    });

    test('copyWith updates desktop tray and notification slots cleanly', () {
      final updated = AppPreferences.defaults.copyWith(
        notificationLeftAction: NotificationAction.shuffle,
        notificationRightAction: NotificationAction.close,
        stopOnTaskRemoved: true,
        minimizeToTrayOnClose: false,
      );

      expect(updated.notificationLeftAction, NotificationAction.shuffle);
      expect(updated.notificationRightAction, NotificationAction.close);
      expect(updated.stopOnTaskRemoved, isTrue);
      expect(updated.minimizeToTrayOnClose, isFalse);
      expect(updated, isNot(AppPreferences.defaults));

      final roundtrip = updated.copyWith(
        notificationLeftAction: NotificationAction.like,
        notificationRightAction: NotificationAction.repeat,
        stopOnTaskRemoved: false,
        minimizeToTrayOnClose: true,
      );
      expect(roundtrip, AppPreferences.defaults);
      expect(roundtrip.hashCode, AppPreferences.defaults.hashCode);
    });
  });
}

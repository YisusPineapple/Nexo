import 'package:drift/drift.dart';

import '../../../domain/entities/app_preferences.dart';

class NotificationActionConverter
    extends TypeConverter<NotificationAction, String> {
  const NotificationActionConverter();

  @override
  NotificationAction fromSql(String fromDb) {
    return NotificationAction.values.firstWhere(
      (action) => action.name == fromDb,
      orElse: () => NotificationAction.none,
    );
  }

  @override
  String toSql(NotificationAction value) => value.name;
}

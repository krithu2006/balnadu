import 'dart:async';
import 'package:jain_stories_app/services/local_notification_service.dart';

class FakeSetupNotifications extends LocalNotificationService {
  bool granted = false, scheduled = true, throwSchedule = false;
  int prompts = 0, schedules = 0, cancels = 0;
  Completer<NotificationPermissionResult>? pending;
  NotificationPermissionResult result = NotificationPermissionResult.granted;
  @override
  Future<bool> permissionsGranted() async => granted;
  @override
  Future<NotificationPermissionResult> requestPermission({
    bool needsScheduling = false,
  }) async {
    prompts++;
    final value = await (pending?.future ?? Future.value(result));
    granted = value == NotificationPermissionResult.granted;
    return value;
  }

  @override
  Future<bool> scheduleDailyReminder() async {
    schedules++;
    if (throwSchedule) throw StateError('Synthetic scheduling failure');
    return scheduled;
  }

  @override
  Future<void> cancelDailyReminder() async {
    cancels++;
  }
}

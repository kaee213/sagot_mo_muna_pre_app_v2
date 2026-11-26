import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/config.dart';
import '../data/models.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _timezonesInitialized = false;

  void _ensureTimezones() {
    if (_timezonesInitialized) return;
    tz_data.initializeTimeZones();
    _timezonesInitialized = true;
  }

  tz.Location _locationFor(String name) {
    try {
      return tz.getLocation(name);
    } catch (_) {
      return tz.getLocation('UTC');
    }
  }

  void _report(String context, Object error) {
    final message = error.toString();
    // Expected before the plugin is attached (for example in unit tests).
    if (message.contains('has not been initialized') ||
        message.contains('MissingPluginException')) {
      return;
    }
    debugPrint('$context: $message');
  }

  Future<void> initialize() async {
    // flutter_local_notifications has no web implementation. The app can still
    // be used as a mock demo in a browser, but reminders are Android-only.
    if (kIsWeb) return;
    _ensureTimezones();
    tz.setLocalLocation(_locationFor(AppConfig.timezone));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      ),
      onDidReceiveNotificationResponse: (response) {
        debugPrint('Notification tapped: ${response.payload}');
      },
    );

    if (!kIsWeb) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      try {
        await android?.requestNotificationsPermission();
      } catch (error) {
        _report('Notification permission skipped', error);
      }
      try {
        await android?.requestExactAlarmsPermission();
      } catch (error) {
        _report('Exact alarm permission skipped', error);
      }
    }
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          'utang_reminders',
          'Utang reminders',
          channelDescription: 'Gentle reminders for IOU due dates',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      );

  int _idFor(String iouId, int index) =>
      (iouId.hashCode & 0x7fffffff) + (index * 101);

  Future<void> cancelIOU(String iouId) async {
    if (kIsWeb) return;
    _ensureTimezones();
    for (var index = 0; index < 8; index++) {
      try {
        await _plugin.cancel(id: _idFor(iouId, index));
      } catch (error) {
        _report('Could not cancel reminder $index', error);
      }
    }
  }

  Future<void> scheduleIOU({
    required IOU iou,
    required ReminderSettings settings,
  }) async {
    if (kIsWeb) return;
    _ensureTimezones();
    await cancelIOU(iou.id);
    final due = iou.dueDate;
    if (!settings.enabled || !iou.remindersEnabled || due == null) return;

    final location = _locationFor(settings.timezone);
    final base = tz.TZDateTime(
      location,
      due.year,
      due.month,
      due.day,
      settings.hour,
      settings.minute,
    );

    final intervals = settings.intervals.isEmpty
        ? AppConfig.defaultReminderIntervals
        : settings.intervals;

    for (var index = 0; index < intervals.length; index++) {
      final scheduled = base.add(Duration(days: intervals[index]));
      if (!scheduled.isAfter(tz.TZDateTime.now(location))) continue;

      final title = intervals[index] == 0
          ? 'Due today: ${iou.note}'
          : 'Follow-up: ${iou.note}';
      final body = intervals[index] == 0
          ? 'May utang na due ngayon. Settle mo na pre.'
          : '${intervals[index]} days na overdue. Gentle nudge lang.';

      try {
        await _plugin.zonedSchedule(
          id: _idFor(iou.id, index),
          title: title,
          body: body,
          scheduledDate: scheduled,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: iou.id,
        );
      } catch (error) {
        _report('Could not schedule reminder ${iou.id}', error);
      }
    }
  }

  Future<void> showTestNotification() async {
    if (kIsWeb) return;
    try {
      await _plugin.show(
        id: 999,
        title: 'Reminders are on',
        body: 'You will be nudged on the due date and afterward.',
        notificationDetails: _details,
        payload: 'test',
      );
    } catch (error) {
      _report('Could not show test notification', error);
    }
  }
}

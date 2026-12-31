import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Task-reminder notifications via flutter_local_notifications.
/// Prayer *alarms* are handled natively (AlarmManager + foreground
/// service) because they must sound through the alarm stream even on
/// silent — tray notifications cannot guarantee that.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(await _deviceLocation());
    } catch (_) {
      // Fall through with UTC; prayer alarms (epoch millis) unaffected.
    }
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        const InitializationSettings(android: android),
      );
      _ready = true;
    } on MissingPluginException {
      // Tests / unsupported platforms: reminders become no-ops.
      _ready = false;
    }
  }

  /// Device IANA timezone id via the native channel (java.util.TimeZone).
  Future<tz.Location> _deviceLocation() async {
    try {
      final id = await const MethodChannel('mosaic/alarms')
          .invokeMethod<String>('localTimezoneId');
      if (id != null && id.isNotEmpty) return tz.getLocation(id);
    } on MissingPluginException {
      // Use UTC fallback.
    }
    return tz.UTC;
  }

  Future<bool> requestPermission() async {
    final impl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await impl?.requestNotificationsPermission() ?? false;
  }

  AndroidNotificationDetails _details(String channelId, String channelName) =>
      AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelName,
        importance: Importance.high,
        priority: Priority.high,
      );

  Future<void> scheduleTaskReminder({
    required int id,
    required String title,
    required DateTime at,
    required String body,
  }) async {
    await init();
    if (!_ready) return;
    final when = tz.TZDateTime.from(at, tz.local);
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      NotificationDetails(
        android: _details('task_reminders', 'Task reminders'),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'task:$id',
    );
  }

  Future<void> cancelTaskReminder(int id) async {
    await init();
    if (!_ready) return;
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() async {
    await init();
    if (!_ready) return;
    await _plugin.cancelAll();
  }
}

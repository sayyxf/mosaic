import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/prayer_core.dart';

/// Bundled tone resource names (android/res/raw/*.wav, generated offline).
const bundledTones = ['tone_gentle', 'tone_chime', 'tone_clear', 'tone_soft'];

/// Bridge to Kotlin AlarmManager / foreground service / permissions.
class AlarmChannel {
  static const _channel = MethodChannel('mosaic/alarms');

  Future<bool> canScheduleExact() async =>
      await _channel.invokeMethod<bool>('canScheduleExact') ?? false;

  Future<bool> notificationsEnabled() async =>
      await _channel.invokeMethod<bool>('notificationsEnabled') ?? false;

  Future<void> openExactAlarmSettings() =>
      _channel.invokeMethod('openExactAlarmSettings');

  Future<void> openNotificationSettings() =>
      _channel.invokeMethod('openNotificationSettings');

  Future<void> openAppSettings() => _channel.invokeMethod('openAppSettings');

  Future<void> requestNotifications() =>
      _channel.invokeMethod('requestNotifications');

  /// ACTION_RINGTONE_PICKER (TYPE_ALARM). Returns uri string or null.
  Future<String?> pickSystemTone() async =>
      _channel.invokeMethod<String>('pickSystemTone');

  /// SAF picker; Kotlin copies the file into app storage and returns its
  /// path, so the alarm still works if the original file is deleted.
  Future<String?> pickCustomToneFile() async =>
      _channel.invokeMethod<String>('pickCustomToneFile');

  Future<void> schedule({
    required int id,
    required DateTime at,
    required String prayerKey,
    required String toneUri,
    required String toneType,
    required bool vibrate,
  }) =>
      _channel.invokeMethod('scheduleAlarm', {
        'id': id,
        'triggerAtMillis': at.millisecondsSinceEpoch,
        'prayer': prayerKey,
        'toneUri': toneUri,
        'toneType': toneType,
        'vibrate': vibrate,
      });

  Future<void> cancel(int id) => _channel.invokeMethod('cancelAlarm', {'id': id});

  /// Mirrors the next-days schedule into SharedPreferences so the boot /
  /// update / timezone receivers can reschedule natively without Dart.
  Future<void> saveScheduleMirror(List<Map<String, Object?>> entries) =>
      _channel.invokeMethod('saveScheduleMirror', {
        'json': jsonEncode(entries),
      });

  Future<void> testTone({
    required String toneUri,
    required String toneType,
    required bool vibrate,
  }) =>
      _channel.invokeMethod('testTone', {
        'toneUri': toneUri,
        'toneType': toneType,
        'vibrate': vibrate,
      });

  Future<void> stopTone() => _channel.invokeMethod('stopTone');
}

int stableAlarmRequestCode(PrayerName prayer, DateTime day) =>
    alarmIdFor(prayer, day);

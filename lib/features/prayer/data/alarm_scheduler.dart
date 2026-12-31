import 'dart:convert';

import '../../../core/db/app_database.dart';
import '../domain/prayer_core.dart';
import '../domain/prayer_engine.dart';
import 'alarm_channel.dart';

/// Schedules the next 7 days of enabled prayer alarms (stable ids, so
/// re-running never duplicates) and mirrors the plan natively for the
/// boot / update / timezone receivers.
Future<void> refreshPrayerAlarms({
  required AlarmChannel channel,
  required List<AlarmSettingsRow> alarms,
  required PrayerSettingsRow settings,
  required bool prayerNotificationsEnabled,
}) async {
  if (settings.latitude == null || settings.longitude == null) return;
  if (!prayerNotificationsEnabled) return;

  final canExact = await channel.canScheduleExact();
  final now = DateTime.now();
  final mirror = <Map<String, Object?>>[];

  for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
    final date = DateTime(now.year, now.month, now.day + dayOffset);
    final adjustments = parseAdjustments(settings.adjustmentsJson);
    final times = computePrayerTimes(
      lat: settings.latitude!,
      lng: settings.longitude!,
      date: date,
      calcKey: settings.calcMethod,
      madhab: settings.madhab,
      adjustments: adjustments,
    );
    for (final entry in times) {
      final alarm = alarms.firstWhere(
        (a) => a.prayer == entry.prayer.storageKey,
        orElse: () => alarms.first,
      );
      if (!alarm.enabled) continue;
      final trigger =
          entry.time.subtract(Duration(minutes: alarm.reminderMinutes));
      if (!trigger.isAfter(now)) continue;
      final id = alarmIdFor(entry.prayer, date);
      await channel.schedule(
        id: id,
        at: trigger,
        prayerKey: entry.prayer.storageKey,
        toneUri: alarm.toneUri ?? 'tone_gentle',
        toneType: alarm.toneType,
        vibrate: alarm.vibrate,
      );
      mirror.add({
        'id': id,
        'triggerAtMillis': trigger.millisecondsSinceEpoch,
        'prayer': entry.prayer.storageKey,
        'toneUri': alarm.toneUri ?? 'tone_gentle',
        'toneType': alarm.toneType,
        'vibrate': alarm.vibrate,
        'exact': canExact,
      });
    }
  }
  await channel.saveScheduleMirror(mirror);
}

Map<PrayerName, int> parseAdjustments(String json) {
  final result = <PrayerName, int>{};
  try {
    final decoded = jsonDecode(json);
    if (decoded is Map) {
      decoded.forEach((k, v) {
        if (v is num) {
          result[prayerNameFromKey(k.toString())] =
              clampAdjustment(v.toInt());
        }
      });
    }
  } catch (_) {
    // Corrupt value -> no adjustments.
  }
  return result;
}

String encodeAdjustments(Map<PrayerName, int> adjustments) => jsonEncode({
      for (final e in adjustments.entries) e.key.storageKey: e.value,
    });

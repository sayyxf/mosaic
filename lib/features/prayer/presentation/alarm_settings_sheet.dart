import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../data/alarm_channel.dart';
import '../data/alarm_repository.dart';
import '../data/alarm_scheduler.dart';
import '../domain/prayer_core.dart';

/// Re-schedules prayer alarms after any alarm-setting change.
Future<void> refreshAlarms(WidgetRef ref) async {
  final db = ref.read(appDatabaseProvider);
  final settings = await ensurePrayerSettings(db);
  final alarms = await ref.read(alarmRepositoryProvider).all();
  final prefs = await ensureUserPreferences(db);
  await refreshPrayerAlarms(
    channel: AlarmChannel(),
    alarms: alarms,
    settings: settings,
    prayerNotificationsEnabled: prefs.prayerNotifications,
  );
}

Future<void> showAlarmSettingsSheet(
  BuildContext context,
  WidgetRef ref,
  AlarmSettingsRow alarm,
) async {
  final prayer = prayerNameFromKey(alarm.prayer);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetCtx) => _AlarmSheet(alarm: alarm, prayer: prayer),
  );
  await refreshAlarms(ref);
}

class _AlarmSheet extends ConsumerStatefulWidget {
  const _AlarmSheet({required this.alarm, required this.prayer});
  final AlarmSettingsRow alarm;
  final PrayerName prayer;

  @override
  ConsumerState<_AlarmSheet> createState() => _AlarmSheetState();
}

class _AlarmSheetState extends ConsumerState<_AlarmSheet> {
  late bool _enabled;
  late String _toneType;
  late String? _toneUri;
  late bool _vibrate;
  late int _snooze;
  late int _reminder;

  @override
  void initState() {
    super.initState();
    _enabled = widget.alarm.enabled;
    _toneType = widget.alarm.toneType;
    _toneUri = widget.alarm.toneUri;
    _vibrate = widget.alarm.vibrate;
    _snooze = widget.alarm.snoozeMinutes;
    _reminder = widget.alarm.reminderMinutes;
  }

  Future<void> _save() async {
    await ref.read(alarmRepositoryProvider).update(
          widget.prayer.storageKey,
          AlarmSettingsRowsCompanion(
            enabled: Value(_enabled),
            toneType: Value(_toneType),
            toneUri: Value(_toneUri),
            vibrate: Value(_vibrate),
            snoozeMinutes: Value(_snooze),
            reminderMinutes: Value(_reminder),
          ),
        );
    if (mounted) setState(() {});
  }

  String get _prayerLabel => context.strings.prayerName(widget.prayer.storageKey);

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$_prayerLabel — ${s.alarmSettings}',
                style: Theme.of(context).textTheme.titleLarge),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.alarmSettings),
              value: _enabled,
              onChanged: (v) {
                _enabled = v;
                _save();
              },
            ),
            Text(s.tone, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            // Bundled tones (offline, always available)
            for (final tone in bundledTones)
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: Text(tone.replaceAll('tone_', '').toUpperCase()),
                value: tone,
                groupValue: _toneType == 'bundled' ? _toneUri : null,
                onChanged: (v) {
                  _toneType = 'bundled';
                  _toneUri = v;
                  _save();
                },
              ),
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              title: Text(s.systemTone),
              value: 'system',
              groupValue: _toneType,
              onChanged: (_) async {
                final uri = await AlarmChannel().pickSystemTone();
                if (uri != null) {
                  _toneType = 'system';
                  _toneUri = uri;
                  _save();
                }
              },
            ),
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              title: Text(s.customFileTone),
              value: 'custom',
              groupValue: _toneType,
              onChanged: (_) async {
                final path = await AlarmChannel().pickCustomToneFile();
                if (path != null) {
                  _toneType = 'custom';
                  _toneUri = path;
                  _save();
                }
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.vibrate),
              value: _vibrate,
              onChanged: (v) {
                _vibrate = v;
                _save();
              },
            ),
            Row(children: [
              Expanded(child: Text(s.snooze)),
              DropdownButton<int>(
                value: _snooze,
                items: [5, 10, 15, 20, 30]
                    .map((m) => DropdownMenuItem(value: m, child: Text('$m ${s.minutes}')))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  _snooze = v;
                  _save();
                },
              ),
            ]),
            Row(children: [
              Expanded(child: Text(s.reminderBefore)),
              DropdownButton<int>(
                value: _reminder,
                items: [
                  DropdownMenuItem(value: 0, child: Text(s.onTime)),
                  for (final m in [5, 10, 15])
                    DropdownMenuItem(value: m, child: Text('$m ${s.minutesBefore}')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  _reminder = v;
                  _save();
                },
              ),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                onPressed: () async {
                  await AlarmChannel().testTone(
                    toneUri: _toneUri ?? 'tone_gentle',
                    toneType: _toneType,
                    vibrate: _vibrate,
                  );
                  await Future.delayed(const Duration(seconds: 5));
                  await AlarmChannel().stopTone();
                },
                child: Text('${s.test} (5s)'),
              ),
            ),
            const SizedBox(height: 8),
            Text(s.batteryNote, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

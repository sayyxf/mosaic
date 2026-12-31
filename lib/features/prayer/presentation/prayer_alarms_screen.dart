import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/common_widgets.dart';
import '../data/alarm_repository.dart';
import '../domain/prayer_core.dart';
import 'alarm_settings_sheet.dart';

/// Per-prayer alarm settings list (each prayer configured independently).
class PrayerAlarmsScreen extends ConsumerWidget {
  const PrayerAlarmsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final alarmsAsync = ref.watch(alarmSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.alarmSettings)),
      body: alarmsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(icon: Icons.error_outline, message: '$e'),
        data: (alarms) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final alarm in alarms) ...[
              Builder(builder: (context) {
                final prayer = prayerNameFromKey(alarm.prayer);
                return MosaicCard(
                  onTap: () => showAlarmSettingsSheet(context, ref, alarm),
                  child: Row(
                    children: [
                      Icon(alarm.enabled
                          ? Icons.alarm_on_outlined
                          : Icons.alarm_off_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.prayerName(prayer.storageKey),
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(
                              '${s.tone}: ${alarm.toneUri ?? ''} • '
                              '${alarm.vibrate ? s.vibrate : '-'} • '
                              '${s.snooze} ${alarm.snoozeMinutes} ${s.minutes}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.battery_saver_outlined),
              label: Text(s.batteryGuide),
              onPressed: () => context.push('/settings/battery-guide'),
            ),
          ],
        ),
      ),
    );
  }
}

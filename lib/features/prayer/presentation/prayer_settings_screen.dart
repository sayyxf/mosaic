import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../data/alarm_scheduler.dart';
import '../domain/prayer_core.dart';
import '../domain/prayer_engine.dart';
import 'alarm_settings_sheet.dart';
import 'location_picker.dart';

class PrayerSettingsScreen extends ConsumerWidget {
  const PrayerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final settingsAsync = ref.watch(prayerSettingsProvider);
    final db = ref.read(appDatabaseProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.prayer)),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(icon: Icons.error_outline, message: '$e'),
        data: (settings) {
          final adjustments = parseAdjustments(settings.adjustmentsJson);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              SectionTitle(s.location),
              const LocationPicker(),
              const SizedBox(height: 16),
              MosaicCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: TextEditingController(
                        text: (settings.latitude == null)
                            ? ''
                            : settings.latitude!.toStringAsFixed(5),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                      decoration: const InputDecoration(
                        labelText: 'Latitude',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (v) async {
                        final lat = double.tryParse(v);
                        if (lat != null) {
                          await updatePrayerSettings(
                            db,
                            PrayerSettingsRowsCompanion(
                                latitude: Value(lat)),
                          );
                          await refreshAlarms(ref);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: TextEditingController(
                        text: (settings.longitude == null)
                            ? ''
                            : settings.longitude!.toStringAsFixed(5),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                      decoration: const InputDecoration(
                        labelText: 'Longitude',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (v) async {
                        final lng = double.tryParse(v);
                        if (lng != null) {
                          await updatePrayerSettings(
                            db,
                            PrayerSettingsRowsCompanion(
                                longitude: Value(lng)),
                          );
                          await refreshAlarms(ref);
                        }
                      },
                    ),
                  ],
                ),
              ),
              SectionTitle(s.calculationMethod),
              MosaicCard(
                child: DropdownButtonFormField<String>(
                  initialValue: settings.calcMethod,
                  decoration: const InputDecoration(border: InputBorder.none),
                  items: [
                    for (final m in calcMethods)
                      DropdownMenuItem(value: m.key, child: Text(m.label(s.tamil))),
                  ],
                  onChanged: (v) async {
                    if (v == null) return;
                    await updatePrayerSettings(
                      db,
                      PrayerSettingsRowsCompanion(calcMethod: Value(v)),
                    );
                    await refreshAlarms(ref);
                  },
                ),
              ),
              SectionTitle(s.asrMethod),
              MosaicCard(
                child: SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'standard', label: Text(s.standard)),
                    ButtonSegment(value: 'hanafi', label: Text(s.hanafi)),
                  ],
                  selected: {settings.madhab},
                  onSelectionChanged: (v) async {
                    await updatePrayerSettings(
                      db,
                      PrayerSettingsRowsCompanion(madhab: Value(v.first)),
                    );
                    await refreshAlarms(ref);
                  },
                ),
              ),
              SectionTitle(s.adjustments),
              MosaicCard(
                child: Column(
                  children: [
                    for (final p in PrayerName.values)
                      _AdjustmentRow(
                        prayer: p,
                        minutes: adjustments[p] ?? 0,
                        onChanged: (minutes) async {
                          final updated = {
                            ...adjustments,
                            p: clampAdjustment(minutes),
                          };
                          await updatePrayerSettings(
                            db,
                            PrayerSettingsRowsCompanion(
                              adjustmentsJson:
                                  Value(encodeAdjustments(updated)),
                            ),
                          );
                          await refreshAlarms(ref);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${s.calculationMethod}: ${calcMethodByKey(settings.calcMethod).label(s.tamil)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                s.prayerTimesDisclaimer,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.alarm_outlined),
                label: Text(s.alarmSettings),
                onPressed: () => context.push('/settings/prayer-alarms'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.battery_saver_outlined),
                label: Text(s.batteryGuide),
                onPressed: () => context.push('/settings/battery-guide'),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: Text(s.showHijri),
                value: settings.showHijri,
                onChanged: (v) => updatePrayerSettings(
                  db,
                  PrayerSettingsRowsCompanion(showHijri: Value(v)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AdjustmentRow extends StatelessWidget {
  const _AdjustmentRow(
      {required this.prayer, required this.minutes, required this.onChanged});
  final PrayerName prayer;
  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return Row(
      children: [
        Expanded(child: Text(s.prayerName(prayer.storageKey))),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: minutes <= -30 ? null : () => onChanged(minutes - 1),
        ),
        SizedBox(
          width: 56,
          child: Text('$minutes',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: minutes >= 30 ? null : () => onChanged(minutes + 1),
        ),
      ],
    );
  }
}

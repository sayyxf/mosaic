import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/db/database_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../data/alarm_channel.dart';
import '../data/alarm_repository.dart';
import '../data/alarm_scheduler.dart';
import '../data/prayer_repository.dart';
import '../domain/prayer_core.dart';
import '../domain/prayer_engine.dart';
import 'alarm_settings_sheet.dart';

class PrayerScreen extends ConsumerStatefulWidget {
  const PrayerScreen({super.key});
  @override
  ConsumerState<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends ConsumerState<PrayerScreen>
    with WidgetsBindingObserver {
  Timer? _ticker;
  DateTime _now = DateTime.now();
  bool _notifOk = true;
  bool _exactOk = true;
  List<int>? _weekCounts;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _loadPermissions();
    _loadWeek();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadPermissions(); // re-check after returning from system settings
      refreshAlarms(ref);
    }
  }

  Future<void> _loadPermissions() async {
    final ch = AlarmChannel();
    try {
      final n = await ch.notificationsEnabled();
      final e = await ch.canScheduleExact();
      if (mounted) {
        setState(() {
          _notifOk = n;
          _exactOk = e;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadWeek() async {
    final counts = await ref.read(prayerRepositoryProvider).last7DaysCounts();
    if (mounted) setState(() => _weekCounts = counts);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final settingsAsync = ref.watch(prayerSettingsProvider);
    final alarmsAsync = ref.watch(alarmSettingsProvider);
    final completionsAsync = ref.watch(todayCompletionsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.prayer),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(icon: Icons.error_outline, message: '$e'),
        data: (settings) {
          if (settings.latitude == null || settings.longitude == null) {
            return EmptyState(
              icon: Icons.location_on_outlined,
              message: s.locationExplain,
              actionLabel: s.openSettings,
              onAction: () => context.push('/settings'),
            );
          }
          final adjustments = parseAdjustments(settings.adjustmentsJson);
          final today = computePrayerTimes(
            lat: settings.latitude!,
            lng: settings.longitude!,
            date: _now,
            calcKey: settings.calcMethod,
            madhab: settings.madhab,
            adjustments: adjustments,
          );
          final tomorrow = computePrayerTimes(
            lat: settings.latitude!,
            lng: settings.longitude!,
            date: _now.add(const Duration(days: 1)),
            calcKey: settings.calcMethod,
            madhab: settings.madhab,
            adjustments: adjustments,
          );
          final tomorrowFajr =
              tomorrow.firstWhere((e) => e.prayer == PrayerName.fajr).time;
          final next = computeNextPrayer(
            now: _now,
            today: today,
            tomorrowFajr: tomorrowFajr,
          );
          final alarms = alarmsAsync.value ?? [];
          final doneKeys = (completionsAsync.value ?? [])
              .map((c) => c.prayer)
              .toSet();
          final timeFmt = DateFormat.jm();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              // Glass countdown header (allowed glass surface).
              Container(
                decoration: BoxDecoration(
                  borderRadius:
                      const BorderRadius.all(Radius.circular(SpaceColors.radius)),
                  color: SpaceColors.prayerSeed.withValues(alpha: 0.16),
                  border: Border.all(
                    color: SpaceColors.prayerSeed.withValues(alpha: 0.35),
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.nextPrayer}: ${s.prayerName(next.entry.prayer.storageKey)}'
                      '${next.isTomorrowFajr ? ' (${timeFmt.format(next.entry.time)})' : ''}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatCountdown(next.countdownFrom(_now)),
                      style: Theme.of(context)
                          .textTheme
                          .displaySmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${calcMethodByKey(settings.calcMethod).label(s.tamil)} • '
                      '${settings.madhab == 'hanafi' ? s.hanafi : s.standard}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // One permission status card; hidden when all granted.
              if (!_notifOk || !_exactOk)
                Card(
                  color: SpaceColors.coral.withValues(alpha: 0.10),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.permissionNeededTitle,
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(s.permissionNeededBody),
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, children: [
                          if (!_notifOk)
                            FilledButton(
                              onPressed: () async {
                                await AlarmChannel().requestNotifications();
                                _loadPermissions();
                              },
                              child: Text(s.requestNotifications),
                            ),
                          if (!_exactOk)
                            FilledButton(
                              onPressed: () async {
                                await AlarmChannel().openExactAlarmSettings();
                                _loadPermissions();
                              },
                              child: Text(s.requestExact),
                            ),
                        ]),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 8),
              for (final entry in today) ...[
                Builder(builder: (context) {
                  final isCurrent = next.prayerToday.isNotEmpty &&
                      next.currentPrayer == entry.prayer;
                  final isNext = !entry.time.isBefore(_now) &&
                      next.entry.prayer == entry.prayer &&
                      !next.isTomorrowFajr;
                  final alarm = alarms.where((a) => a.prayer == entry.prayer.storageKey).firstOrNull;
                  final done = doneKeys.contains(entry.prayer.storageKey);
                  final highlighted = isCurrent || isNext;
                  return MosaicCard(
                    onTap: alarm == null
                        ? null
                        : () => showAlarmSettingsSheet(context, ref, alarm),
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                    child: Row(
                      children: [
                        Icon(prayerIcon(entry.prayer),
                            color: highlighted ? SpaceColors.prayerSeed : scheme.outline),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.prayerName(entry.prayer.storageKey),
                                style: TextStyle(
                                  fontWeight: highlighted
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              Text(timeFmt.format(entry.time)),
                            ],
                          ),
                        ),
                        if (alarm != null)
                          Icon(
                            alarm.enabled
                                ? Icons.alarm_on_outlined
                                : Icons.alarm_off_outlined,
                            color: alarm.enabled
                                ? SpaceColors.prayerSeed
                                : scheme.outline,
                          ),
                        Checkbox(
                          value: done,
                          onChanged: (v) async {
                            await ref
                                .read(prayerRepositoryProvider)
                                .toggleCompletion(entry.prayer, _now, v ?? false);
                            _loadWeek();
                          },
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 8),
              ],

              if (_weekCounts != null &&
                  _weekCounts!.any((c) => c > 0)) ...[
                const SizedBox(height: 8),
                Text(s.thisWeek, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 7; i++) ...[
                      Expanded(
                        child: Column(
                          children: [
                            Text('${_weekCounts![i]}'),
                            const SizedBox(height: 4),
                            Container(
                              height: 8 + _weekCounts![i] * 14.0,
                              decoration: BoxDecoration(
                                color: SpaceColors.prayerSeed.withValues(
                                    alpha: 0.35 + _weekCounts![i] * 0.12),
                                borderRadius: const BorderRadius.all(
                                    Radius.circular(8)),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat.E().format(
                                  _now.subtract(Duration(days: 6 - i))),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (i < 6) const SizedBox(width: 8),
                    ],
                  ],
                ),
              ],

              const SizedBox(height: 16),
              Text(
                s.prayerTimesDisclaimer,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Text(
                s.batteryNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}

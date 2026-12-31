import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/data/quotes.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/hijri.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../notes/data/note_repository.dart';
import '../../planner/data/task_repository.dart';
import '../../planner/presentation/planner_screen.dart';
import '../../prayer/data/alarm_scheduler.dart';
import '../../prayer/domain/prayer_core.dart';
import '../../prayer/domain/prayer_engine.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _greeting(bool tamil) {
    final h = _now.hour;
    final s = context.strings;
    if (h < 12) return s.greetingMorning;
    if (h < 17) return s.greetingAfternoon;
    return s.greetingEvening;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final settingsAsync = ref.watch(prayerSettingsProvider);
    final tasksAsync = ref.watch(allTasksProvider);
    final today = DateTime(_now.year, _now.month, _now.day);

    final quote = quoteForDay(_now);
    final hijri = hijriFromDate(_now);

    return Scaffold(
      appBar: AppBar(
        title: Text('Mosaic'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(_greeting(s.tamil), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(DateFormat.yMMMMEEEEd().format(_now)),
          settingsAsync.whenOrNull(
                data: (settings) => settings.showHijri
                    ? Text(
                        '${s.tamil ? 'ஹிஜ்ரி' : 'Hijri'}: ${hijri.format(tamil: s.tamil)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      )
                    : const SizedBox.shrink(),
              ) ??
              const SizedBox.shrink(),
          const SizedBox(height: 20),

          // Next prayer card
          settingsAsync.when(
            loading: () => const SizedBox(height: 72, child: Center(child: CircularProgressIndicator())),
            error: (e, _) => const SizedBox.shrink(),
            data: (settings) {
              if (settings.latitude == null) {
                return MosaicCard(
                  onTap: () => context.push('/settings'),
                  child: Row(children: [
                    const Icon(Icons.location_on_outlined, color: SpaceColors.prayerSeed),
                    const SizedBox(width: 12),
                    Expanded(child: Text(s.locationExplain)),
                  ]),
                );
              }
              final adjustments = parseAdjustments(settings.adjustmentsJson);
              List<PrayerTimeEntry> timesFor(DateTime d) => computePrayerTimes(
                    lat: settings.latitude!,
                    lng: settings.longitude!,
                    date: d,
                    calcKey: settings.calcMethod,
                    madhab: settings.madhab,
                    adjustments: adjustments,
                  );
              final tomorrowFajr =
                  timesFor(_now.add(const Duration(days: 1)))
                      .firstWhere((e) => e.prayer == PrayerName.fajr)
                      .time;
              final next = computeNextPrayer(
                  now: _now, today: timesFor(_now), tomorrowFajr: tomorrowFajr);
              return MosaicCard(
                onTap: () => context.go('/prayer'),
                child: Row(
                  children: [
                    Icon(prayerIcon(next.entry.prayer),
                        color: SpaceColors.prayerSeed, size: 32),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${s.nextPrayer} • ${s.prayerName(next.entry.prayer.storageKey)}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${DateFormat.jm().format(next.entry.time)} • '
                            '${formatCountdown(next.countdownFrom(_now))}',
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Today's tasks: top 3 by priority, only real data.
          Text(s.todaysTasks, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          tasksAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('$e'),
            data: (tasks) {
              final todayTasks = filterTasks(tasks, 0, today).take(3).toList();
              if (todayTasks.isEmpty) {
                return MosaicCard(
                  child: Row(children: [
                    const Icon(Icons.check_circle_outline),
                    const SizedBox(width: 12),
                    Expanded(child: Text(s.noTasksToday)),
                  ]),
                );
              }
              return Column(
                children: [
                  for (final t in todayTasks)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: MosaicCard(
                        child: Row(
                          children: [
                            Icon(
                              t.priority == 'high'
                                  ? Icons.flag
                                  : Icons.circle_outlined,
                              size: 18,
                              color: t.priority == 'high'
                                  ? SpaceColors.coral
                                  : SpaceColors.plannerSeed,
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                            if (t.dueAt != null)
                              Text(DateFormat.jm().format(t.dueAt!),
                                  style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Quick note
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: SpaceColors.notesSeed,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.add),
            label: Text(s.quickNote),
            onPressed: () async {
              final id = await ref.read(noteRepositoryProvider).create();
              if (context.mounted) context.push('/notes/$id');
            },
          ),
          const SizedBox(height: 20),

          // Daily quote (local verified list, with source).
          Text(s.dailyQuote, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          MosaicCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.tamil ? quote.textTa : quote.textEn,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 6),
                Text('— ${quote.source}',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

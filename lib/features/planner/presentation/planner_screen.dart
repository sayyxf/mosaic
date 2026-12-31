import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../data/task_repository.dart';
import 'task_editor_sheet.dart';

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

List<TaskRow> filterTasks(List<TaskRow> tasks, int tab, DateTime now) {
  // tab: 0 Today, 1 Upcoming, 2 Completed
  final result = <TaskRow>[];
  for (final t in tasks) {
    if (tab == 2) {
      if (t.completed) result.add(t);
      continue;
    }
    if (t.completed) continue;
    final due = t.dueAt;
    if (tab == 0) {
      if (due != null && _isSameDay(due, now)) result.add(t);
      if (due != null && due.isBefore(DateTime(now.year, now.month, now.day))) {
        result.add(t); // overdue shows in Today
      }
    } else {
      if (due == null || due.isAfter(DateTime(now.year, now.month, now.day, 23, 59, 59))) {
        result.add(t);
      }
    }
  }
  result.sort((a, b) {
    final pa = priorityRank(a.priority);
    final pb = priorityRank(b.priority);
    if (pa != pb) return pa - pb;
    final da = a.dueAt ?? DateTime(9999);
    final db = b.dueAt ?? DateTime(9999);
    return da.compareTo(db);
  });
  return result;
}

class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final tasksAsync = ref.watch(allTasksProvider);
    final now = DateTime.now();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.planner),
          bottom: TabBar(
            tabs: [Tab(text: s.today), Tab(text: s.upcoming), Tab(text: s.completed)],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: SpaceColors.plannerSeed,
          foregroundColor: Colors.white,
          onPressed: () => showTaskEditor(context, ref),
          child: const Icon(Icons.add),
        ),
        body: tasksAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(icon: Icons.error_outline, message: '$e'),
          data: (tasks) => TabBarView(
            children: [
              for (var tab = 0; tab < 3; tab++)
                _TaskList(tasks: filterTasks(tasks, tab, now), tab: tab),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskList extends ConsumerWidget {
  const _TaskList({required this.tasks, required this.tab});
  final List<TaskRow> tasks;
  final int tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    if (tasks.isEmpty) {
      return EmptyState(
        icon: Icons.event_note_outlined,
        message: s.noTasks,
        actionLabel: tab == 2 ? null : s.addTask,
        onAction: () => showTaskEditor(context, ref),
      );
    }
    final timeFmt = DateFormat.jm();
    final dateFmt = DateFormat.yMMMd();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: tasks.length,
      itemBuilder: (context, i) {
        final t = tasks[i];
        final color = switch (t.priority) {
          'high' => SpaceColors.coral,
          'medium' => SpaceColors.plannerSeed,
          _ => Theme.of(context).colorScheme.outline,
        };
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: MosaicCard(
            onTap: () => showTaskEditor(context, ref, task: t),
            child: Row(
              children: [
                Checkbox(
                  value: t.completed,
                  onChanged: (v) async {
                    final repo = ref.read(taskRepositoryProvider);
                    if (v == true) {
                      await repo.completeTask(t);
                    } else {
                      await repo.reopenTask(t.id);
                    }
                  },
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.title,
                        style: TextStyle(
                          decoration: t.completed
                              ? TextDecoration.lineThrough
                              : null,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (t.dueAt != null)
                        Text(
                          '${dateFmt.format(t.dueAt!)} • ${timeFmt.format(t.dueAt!)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      if ((t.notes ?? '').isNotEmpty)
                        Text(t.notes!,
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/notifications/notification_service.dart';
import '../domain/recurrence.dart';

int priorityRank(String p) => switch (p) {
      'high' => 0,
      'medium' => 1,
      _ => 2,
    };

class TaskRepository {
  TaskRepository(this.db);
  final AppDatabase db;

  Stream<List<TaskRow>> watchAll() =>
      (db.select(db.tasks)..orderBy([(t) => OrderingTerm.asc(t.dueAt)]))
          .watch();

  Future<int> insert(TasksCompanion c) =>
      db.into(db.tasks).insert(c.copyWith(
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ));

  Future<void> updateTask(int id, TasksCompanion patch) async {
    await (db.update(db.tasks)..where((t) => t.id.equals(id)))
        .write(patch.copyWith(updatedAt: Value(DateTime.now())));
  }

  Future<TaskRow?> byId(int id) =>
      (db.select(db.tasks)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> deleteTask(int id) async {
    await NotificationService.instance.cancelTaskReminder(id);
    await (db.delete(db.tasks)..where((t) => t.id.equals(id))).go();
  }

  /// Marks complete. For recurring tasks, spawns the next occurrence once
  /// (guarded by a unique occurrenceKey) and keeps the series going.
  Future<void> completeTask(TaskRow task) async {
    final now = DateTime.now();
    await updateTask(
      task.id,
      TasksCompanion(
        completed: const Value(true),
        completedAt: Value(now),
      ),
    );
    await NotificationService.instance.cancelTaskReminder(task.id);

    final rule = RecurrenceRule.decode(task.recurrence);
    if (!rule.isRecurring) return;
    final anchor = task.dueAt ?? now;
    final next = rule.nextOccurrence(anchor, now);
    if (next == null) return;
    final key = occurrenceKey(task.id, next);
    final duplicate = await (db.select(db.tasks)
          ..where((t) => t.occurrenceKey.equals(key)))
        .getSingleOrNull();
    if (duplicate != null) return;

    final newId = await insert(TasksCompanion(
      title: Value(task.title),
      notes: Value(task.notes),
      priority: Value(task.priority),
      dueAt: Value(next),
      durationMinutes: Value(task.durationMinutes),
      reminderMinutes: Value(task.reminderMinutes),
      recurrence: Value(task.recurrence),
      occurrenceKey: Value(key),
    ));
    await scheduleReminderForId(newId);
  }

  Future<void> reopenTask(int id) => updateTask(
        id,
        TasksCompanion(
          completed: const Value(false),
          completedAt: const Value(null),
        ),
      );

  Future<void> scheduleReminderForId(int id) async {
    final task = await byId(id);
    if (task == null) return;
    // Always cancel first so edits (incl. reminder=off) can't leave stale ones.
    await NotificationService.instance.cancelTaskReminder(id);
    if (task.completed || task.dueAt == null) return;
    final minutes = task.reminderMinutes;
    if (minutes <= 0) return;
    final at = task.dueAt!.subtract(Duration(minutes: minutes));
    if (!at.isAfter(DateTime.now())) return;
    await NotificationService.instance.scheduleTaskReminder(
      id: id,
      title: task.title,
      at: at,
      body: task.notes ?? '',
    );
  }
}

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => TaskRepository(ref.watch(appDatabaseProvider)),
);

final allTasksProvider = StreamProvider<List<TaskRow>>(
  (ref) => ref.watch(taskRepositoryProvider).watchAll(),
);

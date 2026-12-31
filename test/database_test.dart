import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mosaic/core/db/app_database.dart';
import 'package:mosaic/core/db/database_provider.dart';
import 'package:mosaic/features/notes/data/note_repository.dart';
import 'package:mosaic/features/planner/data/task_repository.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async => db.close());

  test('schema v1 opens in-memory and singleton rows are created', () async {
    final prefs = await ensureUserPreferences(db);
    expect(prefs.themeMode, 'system');
    expect(prefs.onboarded, isFalse);
    final settings = await ensurePrayerSettings(db);
    expect(settings.calcMethod, 'muslim_world_league');
  });

  test('task insert + recurrence spawn uses unique occurrenceKey', () async {
    final repo = TaskRepository(db);
    final id = await repo.insert(TasksCompanion(
      title: const Value('Prayer practice'),
      dueAt: Value(DateTime(2026, 1, 10, 9, 0)),
      recurrence: const Value('daily'),
    ));
    final task = (await repo.byId(id))!;
    await repo.completeTask(task);
    final all = await db.select(db.tasks).get();
    expect(all.length, 2, reason: 'completed + next occurrence');
    final pending = all.where((t) => !t.completed).single;
    expect(pending.dueAt, DateTime(2026, 1, 11, 9, 0));
    expect(pending.occurrenceKey, isNotNull);
  });

  test('note trash keeps row for 30 days then purge removes it', () async {
    final repo = NoteRepository(db);
    final id = await repo.create(title: 'Old', body: 'text');
    await repo.moveToTrash(id);
    expect(await repo.byId(id), isNotNull);
    // Force an old deletedAt, then purge.
    await (db.update(db.notes)..where((t) => t.id.equals(id))).write(
      NotesCompanion(
          deletedAt: Value(DateTime.now().subtract(const Duration(days: 31)))),
    );
    await repo.purgeOldTrash();
    expect(await repo.byId(id), isNull);
  });
}

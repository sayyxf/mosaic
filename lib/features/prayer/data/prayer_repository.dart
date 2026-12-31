import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../domain/prayer_core.dart';

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class PrayerRepository {
  PrayerRepository(this.db);
  final AppDatabase db;

  Stream<List<PrayerCompletionRow>> watchCompletionsFor(DateTime day) =>
      (db.select(db.prayerCompletions)
            ..where((t) => t.date.equals(dateKey(day))))
          .watch();

  Future<void> toggleCompletion(PrayerName prayer, DateTime day, bool done) async {
    final q = db.select(db.prayerCompletions)
      ..where((t) =>
          t.prayer.equals(prayer.storageKey) & t.date.equals(dateKey(day)));
    final existing = await q.getSingleOrNull();
    if (done && existing == null) {
      await db.into(db.prayerCompletions).insert(PrayerCompletionsCompanion(
            prayer: Value(prayer.storageKey),
            date: Value(dateKey(day)),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ));
    } else if (!done && existing != null) {
      await (db.delete(db.prayerCompletions)
            ..where((t) => t.id.equals(existing.id)))
          .go();
    }
  }

  /// Completion counts for the last 7 days (oldest first).
  Future<List<int>> last7DaysCounts() async {
    final now = DateTime.now();
    final counts = <int>[];
    for (var i = 6; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day - i);
      final rows = await (db.select(db.prayerCompletions)
            ..where((t) => t.date.equals(dateKey(day))))
          .get();
      counts.add(rows.length);
    }
    return counts;
  }
}

final prayerRepositoryProvider = Provider<PrayerRepository>(
  (ref) => PrayerRepository(ref.watch(appDatabaseProvider)),
);

final todayCompletionsProvider =
    StreamProvider<List<PrayerCompletionRow>>((ref) {
  return ref.watch(prayerRepositoryProvider).watchCompletionsFor(DateTime.now());
});

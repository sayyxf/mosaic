import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../domain/prayer_core.dart';

class AlarmRepository {
  AlarmRepository(this.db);
  final AppDatabase db;

  /// Ensures one alarm_settings row per prayer exists; returns all five.
  Future<List<AlarmSettingsRow>> all() async {
    for (final p in PrayerName.values) {
      final exists = await (db.select(db.alarmSettingsRows)
            ..where((t) => t.prayer.equals(p.storageKey)))
          .getSingleOrNull();
      if (exists == null) {
        await db.into(db.alarmSettingsRows).insert(
              AlarmSettingsRowsCompanion(
                prayer: Value(p.storageKey),
                enabled: Value(p == PrayerName.fajr),
                toneUri: const Value('tone_gentle'),
                updatedAt: Value(DateTime.now()),
              ),
            );
      }
    }
    final rows = await db.select(db.alarmSettingsRows).get();
    rows.sort((a, b) => prayerNameFromKey(a.prayer).index
        .compareTo(prayerNameFromKey(b.prayer).index));
    return rows;
  }

  Stream<List<AlarmSettingsRow>> watchAll() async* {
    await all();
    yield* db.select(db.alarmSettingsRows).watch();
  }

  Future<void> update(String prayerKey, AlarmSettingsRowsCompanion patch) async {
    await (db.update(db.alarmSettingsRows)
          ..where((t) => t.prayer.equals(prayerKey)))
        .write(patch.copyWith(updatedAt: Value(DateTime.now())));
  }
}

final alarmRepositoryProvider = Provider<AlarmRepository>(
  (ref) => AlarmRepository(ref.watch(appDatabaseProvider)),
);

final alarmSettingsProvider = StreamProvider<List<AlarmSettingsRow>>((ref) {
  final repo = ref.watch(alarmRepositoryProvider);
  return repo.watchAll().asyncMap((rows) async {
    final sorted = [...rows]
      ..sort((a, b) => prayerNameFromKey(a.prayer).index
          .compareTo(prayerNameFromKey(b.prayer).index));
    return sorted;
  });
});

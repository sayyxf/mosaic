import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Overridden in main() with the file-backed database.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('appDatabaseProvider must be overridden in main()');
});

/// Singleton row helpers (id = 1) for prayer_settings / user_preferences.
Future<PrayerSettingsRow> ensurePrayerSettings(AppDatabase db) async {
  final existing = await db.select(db.prayerSettingsRows).getSingleOrNull();
  if (existing != null) return existing;
  final id = await db.into(db.prayerSettingsRows).insert(
        PrayerSettingsRowsCompanion(
          latitude: const Value(null),
          longitude: const Value(null),
          updatedAt: Value(DateTime.now()),
        ),
      );
  return (await db.select(db.prayerSettingsRows).getSingleOrNull()) ??
      PrayerSettingsRow(
        id: id,
        latitude: null,
        longitude: null,
        cityName: null,
        calcMethod: 'muslim_world_league',
        madhab: 'standard',
        adjustmentsJson: '{}',
        showHijri: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
}

Future<UserPreferencesRow> ensureUserPreferences(AppDatabase db) async {
  final existing = await db.select(db.userPreferencesRows).getSingleOrNull();
  if (existing != null) return existing;
  await db.into(db.userPreferencesRows).insert(
        UserPreferencesRowsCompanion(updatedAt: Value(DateTime.now())),
      );
  return (await db.select(db.userPreferencesRows).getSingleOrNull())!;
}

final userPreferencesProvider = StreamProvider<UserPreferencesRow>((ref) async* {
  final db = ref.watch(appDatabaseProvider);
  await ensureUserPreferences(db);
  yield* (db.select(db.userPreferencesRows)
        ..orderBy([(t) => OrderingTerm.asc(t.id)])
        ..limit(1))
      .watchSingle();
});

final prayerSettingsProvider = StreamProvider<PrayerSettingsRow>((ref) async* {
  final db = ref.watch(appDatabaseProvider);
  await ensurePrayerSettings(db);
  yield* (db.select(db.prayerSettingsRows)
        ..orderBy([(t) => OrderingTerm.asc(t.id)])
        ..limit(1))
      .watchSingle();
});

Future<void> updateUserPreferences(
  AppDatabase db,
  UserPreferencesRowsCompanion patch,
) async {
  final row = await ensureUserPreferences(db);
  await (db.update(db.userPreferencesRows)..where((t) => t.id.equals(row.id)))
      .write(patch.copyWith(updatedAt: Value(DateTime.now())));
}

Future<void> updatePrayerSettings(
  AppDatabase db,
  PrayerSettingsRowsCompanion patch,
) async {
  final row = await ensurePrayerSettings(db);
  await (db.update(db.prayerSettingsRows)..where((t) => t.id.equals(row.id)))
      .write(patch.copyWith(updatedAt: Value(DateTime.now())));
}

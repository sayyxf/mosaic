import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// Local SQLite schema (Drift). Version 1.
/// Rule: migrations must never drop user data — only add/alter safely.
@DriftDatabase(tables: [
  Tasks,
  Notes,
  Tags,
  PrayerSettingsRows,
  PrayerCompletions,
  AlarmSettingsRows,
  UserPreferencesRows,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async => m.createAll(),
        // v1 -> future: add tables/columns only, backfill defaults.
        // Never drop user data during migration.
        onUpgrade: (m, from, to) async {},
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

@DataClassName('TaskRow')
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get notes => text().nullable()();
  TextColumn get priority => text().withDefault(const Constant('medium'))();
  DateTimeColumn get dueAt => dateTime().nullable()();
  IntColumn get durationMinutes => integer().nullable()();
  IntColumn get reminderMinutes => integer().withDefault(const Constant(0))();
  TextColumn get recurrence => text().withDefault(const Constant('none'))();
  TextColumn get occurrenceKey => text().nullable().unique()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('NoteRow')
class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().withDefault(const Constant(''))();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  BoolColumn get favourite => boolean().withDefault(const Constant(false))();
  TextColumn get tagsText => text().withDefault(const Constant(''))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('TagRow')
class Tags extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('PrayerSettingsRow')
class PrayerSettingsRows extends Table {
  @override
  String get tableName => 'prayer_settings';
  IntColumn get id => integer().autoIncrement()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  TextColumn get cityName => text().nullable()();
  TextColumn get calcMethod => text().withDefault(const Constant('muslim_world_league'))();
  TextColumn get madhab => text().withDefault(const Constant('standard'))();
  /// JSON map: {"fajr": 2, "dhuhr": 0, ...} minutes, -30..+30.
  TextColumn get adjustmentsJson => text().withDefault(const Constant('{}'))();
  BoolColumn get showHijri => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('PrayerCompletionRow')
class PrayerCompletions extends Table {
  @override
  String get tableName => 'prayer_completions';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get prayer => text()();
  /// yyyy-MM-dd local date.
  TextColumn get date => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {prayer, date}
      ];
}

@DataClassName('AlarmSettingsRow')
class AlarmSettingsRows extends Table {
  @override
  String get tableName => 'alarm_settings';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get prayer => text().unique()();
  BoolColumn get enabled => boolean().withDefault(const Constant(false))();
  /// system | bundled | custom
  TextColumn get toneType => text().withDefault(const Constant('bundled'))();
  TextColumn get toneUri => text().nullable()();
  BoolColumn get vibrate => boolean().withDefault(const Constant(true))();
  IntColumn get snoozeMinutes => integer().withDefault(const Constant(10))();
  /// 0 = on time, else minutes before the prayer.
  IntColumn get reminderMinutes => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('UserPreferencesRow')
class UserPreferencesRows extends Table {
  @override
  String get tableName => 'user_preferences';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get themeMode => text().withDefault(const Constant('system'))();
  TextColumn get language => text().withDefault(const Constant('en'))();
  BoolColumn get onboarded => boolean().withDefault(const Constant(false))();
  BoolColumn get prayerNotifications => boolean().withDefault(const Constant(true))();
  BoolColumn get taskReminders => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

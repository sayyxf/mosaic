import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/db/app_database.dart';

/// Local JSON export/import. No network anywhere.
class BackupService {
  BackupService(this.db);
  final AppDatabase db;

  Future<Map<String, dynamic>> _snapshot() async {
    final tasks = await db.select(db.tasks).get();
    final notes = await db.select(db.notes).get();
    final completions = await db.select(db.prayerCompletions).get();
    final alarms = await db.select(db.alarmSettingsRows).get();
    final prayerSettings = await db.select(db.prayerSettingsRows).get();
    final prefs = await db.select(db.userPreferencesRows).get();
    return {
      'app': 'mosaic',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'tasks': tasks.map(_taskJson).toList(),
      'notes': notes.map(_noteJson).toList(),
      'prayerCompletions': completions
          .map((c) => {'prayer': c.prayer, 'date': c.date})
          .toList(),
      'alarmSettings': alarms
          .map((a) => {
                'prayer': a.prayer,
                'enabled': a.enabled,
                'toneType': a.toneType,
                'toneUri': a.toneUri,
                'vibrate': a.vibrate,
                'snoozeMinutes': a.snoozeMinutes,
                'reminderMinutes': a.reminderMinutes,
              })
          .toList(),
      'prayerSettings': prayerSettings
          .map((r) => {
                'latitude': r.latitude,
                'longitude': r.longitude,
                'cityName': r.cityName,
                'calcMethod': r.calcMethod,
                'madhab': r.madhab,
                'adjustmentsJson': r.adjustmentsJson,
                'showHijri': r.showHijri,
              })
          .toList(),
      'userPreferences': prefs
          .map((r) => {
                'themeMode': r.themeMode,
                'language': r.language,
                'onboarded': r.onboarded,
                'prayerNotifications': r.prayerNotifications,
                'taskReminders': r.taskReminders,
              })
          .toList(),
    };
  }

  Map<String, dynamic> _taskJson(TaskRow t) => {
        'title': t.title,
        'notes': t.notes,
        'priority': t.priority,
        'dueAt': t.dueAt?.toIso8601String(),
        'durationMinutes': t.durationMinutes,
        'reminderMinutes': t.reminderMinutes,
        'recurrence': t.recurrence,
        'occurrenceKey': t.occurrenceKey,
        'completed': t.completed,
        'completedAt': t.completedAt?.toIso8601String(),
      };

  Map<String, dynamic> _noteJson(NoteRow n) => {
        'title': n.title,
        'body': n.body,
        'pinned': n.pinned,
        'favourite': n.favourite,
        'tagsText': n.tagsText,
        'deletedAt': n.deletedAt?.toIso8601String(),
      };

  /// Writes mosaic-backup-<timestamp>.json into app documents and returns path.
  Future<String> exportToFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');
    final file = File(p.join(dir.path, 'mosaic-backup-$stamp.json'));
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(await _snapshot()));
    return file.path;
  }

  /// Replaces tasks/notes/completions/alarm settings etc. from [jsonText].
  /// Current data is not backed up automatically — the UI confirms first.
  Future<void> importFromJson(String jsonText) async {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map || decoded['app'] != 'mosaic') {
      throw const FormatException('Not a Mosaic backup file');
    }
    await db.transaction(() async {
      await db.delete(db.tasks).go();
      await db.delete(db.notes).go();
      await db.delete(db.prayerCompletions).go();
      await db.delete(db.alarmSettingsRows).go();
      await db.delete(db.prayerSettingsRows).go();
      await db.delete(db.userPreferencesRows).go();

      for (final raw in (decoded['tasks'] as List? ?? [])) {
        final m = Map<String, dynamic>.from(raw as Map);
        await db.into(db.tasks).insert(TasksCompanion(
              title: Value(m['title'] as String? ?? ''),
              notes: Value(m['notes'] as String?),
              priority: Value(m['priority'] as String? ?? 'medium'),
              dueAt: Value(_parseDate(m['dueAt'])),
              durationMinutes: Value((m['durationMinutes'] as num?)?.toInt()),
              reminderMinutes:
                  Value((m['reminderMinutes'] as num?)?.toInt() ?? 0),
              recurrence: Value(m['recurrence'] as String? ?? 'none'),
              occurrenceKey: Value(m['occurrenceKey'] as String?),
              completed: Value(m['completed'] as bool? ?? false),
              completedAt: Value(_parseDate(m['completedAt'])),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ));
      }
      for (final raw in (decoded['notes'] as List? ?? [])) {
        final m = Map<String, dynamic>.from(raw as Map);
        await db.into(db.notes).insert(NotesCompanion(
              title: Value(m['title'] as String? ?? ''),
              body: Value(m['body'] as String? ?? ''),
              pinned: Value(m['pinned'] as bool? ?? false),
              favourite: Value(m['favourite'] as bool? ?? false),
              tagsText: Value(m['tagsText'] as String? ?? ''),
              deletedAt: Value(_parseDate(m['deletedAt'])),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ));
      }
      for (final raw in (decoded['prayerCompletions'] as List? ?? [])) {
        final m = Map<String, dynamic>.from(raw as Map);
        await db.into(db.prayerCompletions).insert(
              PrayerCompletionsCompanion(
                prayer: Value(m['prayer'] as String),
                date: Value(m['date'] as String),
                createdAt: Value(DateTime.now()),
                updatedAt: Value(DateTime.now()),
              ),
            );
      }
      for (final raw in (decoded['alarmSettings'] as List? ?? [])) {
        final m = Map<String, dynamic>.from(raw as Map);
        await db.into(db.alarmSettingsRows).insert(
              AlarmSettingsRowsCompanion(
                prayer: Value(m['prayer'] as String),
                enabled: Value(m['enabled'] as bool? ?? false),
                toneType: Value(m['toneType'] as String? ?? 'bundled'),
                toneUri: Value(m['toneUri'] as String?),
                vibrate: Value(m['vibrate'] as bool? ?? true),
                snoozeMinutes:
                    Value((m['snoozeMinutes'] as num?)?.toInt() ?? 10),
                reminderMinutes:
                    Value((m['reminderMinutes'] as num?)?.toInt() ?? 0),
                createdAt: Value(DateTime.now()),
                updatedAt: Value(DateTime.now()),
              ),
            );
      }
      for (final raw in (decoded['prayerSettings'] as List? ?? [])) {
        final m = Map<String, dynamic>.from(raw as Map);
        await db.into(db.prayerSettingsRows).insert(
              PrayerSettingsRowsCompanion(
                latitude: Value((m['latitude'] as num?)?.toDouble()),
                longitude: Value((m['longitude'] as num?)?.toDouble()),
                cityName: Value(m['cityName'] as String?),
                calcMethod: Value(m['calcMethod'] as String? ?? 'muslim_world_league'),
                madhab: Value(m['madhab'] as String? ?? 'standard'),
                adjustmentsJson: Value(m['adjustmentsJson'] as String? ?? '{}'),
                showHijri: Value(m['showHijri'] as bool? ?? true),
                createdAt: Value(DateTime.now()),
                updatedAt: Value(DateTime.now()),
              ),
            );
      }
      for (final raw in (decoded['userPreferences'] as List? ?? [])) {
        final m = Map<String, dynamic>.from(raw as Map);
        await db.into(db.userPreferencesRows).insert(
              UserPreferencesRowsCompanion(
                themeMode: Value(m['themeMode'] as String? ?? 'system'),
                language: Value(m['language'] as String? ?? 'en'),
                onboarded: Value(m['onboarded'] as bool? ?? true),
                prayerNotifications:
                    Value(m['prayerNotifications'] as bool? ?? true),
                taskReminders: Value(m['taskReminders'] as bool? ?? true),
                createdAt: Value(DateTime.now()),
                updatedAt: Value(DateTime.now()),
              ),
            );
      }
    });
  }

  Future<void> deleteAllData() async {
    await db.transaction(() async {
      await db.delete(db.tasks).go();
      await db.delete(db.notes).go();
      await db.delete(db.tags).go();
      await db.delete(db.prayerCompletions).go();
      await db.delete(db.alarmSettingsRows).go();
      await db.delete(db.prayerSettingsRows).go();
      await db.delete(db.userPreferencesRows).go();
    });
  }

  DateTime? _parseDate(Object? v) =>
      v is String ? DateTime.tryParse(v) : null;
}

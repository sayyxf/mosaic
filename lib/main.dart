import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/db/app_database.dart';
import 'core/db/database_provider.dart';
import 'core/notifications/notification_service.dart';
import 'features/notes/data/note_repository.dart';
import 'features/prayer/data/alarm_channel.dart';
import 'features/prayer/data/alarm_repository.dart';
import 'features/prayer/data/alarm_scheduler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final docs = await getApplicationDocumentsDirectory();
  final dbFile = File(p.join(docs.path, 'mosaic.sqlite'));
  final db = AppDatabase(NativeDatabase.createInBackground(dbFile));

  await NotificationService.instance.init();

  // Housekeeping + alarm reschedule on every start (dates/timezone may
  // have changed while the app was closed).
  unawaited(_onStart(db));

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
      ],
      child: const MosaicApp(),
    ),
  );
}

Future<void> _onStart(AppDatabase db) async {
  await NoteRepository(db).purgeOldTrash();
  final settings = await ensurePrayerSettings(db);
  final prefs = await ensureUserPreferences(db);
  final alarms = await AlarmRepository(db).all();
  await refreshPrayerAlarms(
    channel: AlarmChannel(),
    alarms: alarms,
    settings: settings,
    prayerNotificationsEnabled: prefs.prayerNotifications,
  );
}

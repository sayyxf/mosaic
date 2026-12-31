import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../prayer/data/alarm_channel.dart';
import '../../prayer/presentation/alarm_settings_sheet.dart';
import '../data/backup_service.dart';

const appVersion = '1.0.0';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final prefsAsync = ref.watch(userPreferencesProvider);
    final db = ref.read(appDatabaseProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: prefsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(icon: Icons.error_outline, message: '$e'),
        data: (prefs) => ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            // Appearance
            SectionTitle(s.appearance),
            MosaicCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.theme),
                    trailing: DropdownButton<String>(
                      value: prefs.themeMode,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(value: 'light', child: Text(s.light)),
                        DropdownMenuItem(value: 'dark', child: Text(s.dark)),
                        DropdownMenuItem(value: 'system', child: Text(s.system)),
                      ],
                      onChanged: (v) => updateUserPreferences(
                        db,
                        UserPreferencesRowsCompanion(
                            themeMode: Value(v ?? 'system')),
                      ),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.language),
                    trailing: DropdownButton<String>(
                      value: prefs.language,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(value: 'en', child: Text(s.englishLabel)),
                        DropdownMenuItem(value: 'ta', child: Text(s.tamilLabel)),
                      ],
                      onChanged: (v) => updateUserPreferences(
                        db,
                        UserPreferencesRowsCompanion(
                            language: Value(v ?? 'en')),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Prayer
            SectionTitle(s.prayer),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  MosaicCard(
                    onTap: () => context.push('/settings/prayer'),
                    child: _row(context, Icons.mosque_outlined,
                        '${s.location} • ${s.calculationMethod} • ${s.asrMethod} • ${s.adjustments}'),
                  ),
                  const SizedBox(height: 8),
                  MosaicCard(
                    onTap: () => context.push('/settings/prayer-alarms'),
                    child: _row(context, Icons.alarm_outlined,
                        '${s.alarmSettings} • ${s.tone} • ${s.vibrate}'),
                  ),
                  const SizedBox(height: 8),
                  MosaicCard(
                    onTap: () => context.push('/settings/battery-guide'),
                    child: _row(context, Icons.battery_saver_outlined,
                        s.batteryGuide),
                  ),
                ],
              ),
            ),

            // Notifications
            SectionTitle(s.notificationsGroup),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MosaicCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.taskReminders),
                      value: prefs.taskReminders,
                      onChanged: (v) async {
                        await updateUserPreferences(
                          db,
                          UserPreferencesRowsCompanion(
                              taskReminders: Value(v)),
                        );
                        if (!v) await NotificationService.instance.cancelAll();
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.prayerNotifications),
                      subtitle: Text(s.batteryNote,
                          style: Theme.of(context).textTheme.bodySmall),
                      value: prefs.prayerNotifications,
                      onChanged: (v) async {
                        await updateUserPreferences(
                          db,
                          UserPreferencesRowsCompanion(
                              prayerNotifications: Value(v)),
                        );
                        await refreshAlarms(ref);
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Data
            SectionTitle(s.dataGroup),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  MosaicCard(
                    onTap: () async {
                      final path =
                          await BackupService(db).exportToFile();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${s.exportDone}: $path')),
                        );
                      }
                    },
                    child: _row(context, Icons.upload_file_outlined,
                        s.exportData),
                  ),
                  const SizedBox(height: 8),
                  MosaicCard(
                    onTap: () async {
                      final result = await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['json'],
                      );
                      final path = result?.files.single.path;
                      if (path == null || !context.mounted) return;
                      final confirmed = await _confirm(
                        context,
                        s.importData,
                        s.deleteAllConfirm,
                      );
                      if (confirmed != true) return;
                      try {
                        await BackupService(db)
                            .importFromJson(await File(path).readAsString());
                        await refreshAlarms(ref);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(s.importDone)));
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('$e')));
                        }
                      }
                    },
                    child: _row(context, Icons.download_outlined,
                        s.importData),
                  ),
                  const SizedBox(height: 8),
                  MosaicCard(
                    onTap: () async {
                      // Double confirmation for delete-all.
                      final first = await _confirm(
                        context,
                        s.deleteAllData,
                        s.deleteAllConfirm,
                      );
                      if (first != true || !context.mounted) return;
                      final second = await _confirm(
                        context,
                        s.deleteAllData,
                        s.deleteAllConfirm,
                      );
                      if (second != true) return;
                      await BackupService(db).deleteAllData();
                      await AlarmChannel().saveScheduleMirror(const []);
                      await NotificationService.instance.cancelAll();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(s.done)));
                      }
                    },
                    child: Row(
                      children: [
                        const Icon(Icons.delete_forever_outlined,
                            color: SpaceColors.coral),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(s.deleteAllData,
                              style: const TextStyle(
                                  color: SpaceColors.coral)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // About
            SectionTitle(s.aboutGroup),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MosaicCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mosaic', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text('${s.version} $appVersion'),
                    Text(s.madeBy),
                    const SizedBox(height: 8),
                    Text(s.privacyText),
                    const SizedBox(height: 12),
                    // Explicitly NOT in MVP (placeholders for later releases).
                    Text(
                      s.tamil
                          ? 'பின்னர்: இலக்குகள், பழக்கங்கள், நுண்ணறிவுகள், Qibla, Tasbih, விட்ஜெட்டுகள், கிளவுட் ஒத்திசைவு, Ramadan பயன்முறை.'
                          : 'Later: Goals, Habits, Insights, Qibla, Tasbih, widgets, cloud sync, Ramadan mode.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, IconData icon, String label) => Row(
        children: [
          Icon(icon),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          const Icon(Icons.chevron_right),
        ],
      );

  Future<bool?> _confirm(BuildContext ctx, String title, String body) {
    final s = ctx.strings;
    return showDialog<bool>(
      context: ctx,
      builder: (dctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dctx, false),
              child: Text(s.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: SpaceColors.coral),
            onPressed: () => Navigator.pop(dctx, true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
  }
}

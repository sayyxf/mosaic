import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../../prayer/data/alarm_channel.dart';
import '../../prayer/presentation/alarm_settings_sheet.dart';
import '../../prayer/presentation/location_picker.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;
  String _language = 'en';

  bool get _isLast => _index == 2;

  Future<void> _finish() async {
    final db = ref.read(appDatabaseProvider);
    await updateUserPreferences(
      db,
      UserPreferencesRowsCompanion(
        language: Value(_language),
        onboarded: const Value(true),
      ),
    );
    await refreshAlarms(ref);
    if (mounted) context.go('/home');
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(_language == 'ta');
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _finish,
                child: Text(s.skip),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _page,
                onPageChanged: (i) => setState(() => _index = i),
                children: [
                  _languagePage(s),
                  _locationPage(s),
                  _permissionsPage(s),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  Container(
                    width: i == _index ? 22 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i == _index
                          ? SpaceColors.prayerSeed
                          : Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Row(
                children: [
                  if (_index > 0)
                    OutlinedButton(
                      onPressed: () => _page.previousPage(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                      ),
                      child: Text(s.back),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _isLast
                        ? _finish
                        : () => _page.nextPage(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOut,
                            ),
                    child: Text(_isLast ? s.getStarted : s.next),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _languagePage(AppStrings s) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.welcome, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(s.chooseLanguage),
            const SizedBox(height: 20),
            RadioListTile<String>(
              title: Text(s.englishLabel),
              value: 'en',
              groupValue: _language,
              onChanged: (v) => setState(() => _language = v ?? 'en'),
            ),
            RadioListTile<String>(
              title: Text(s.tamilLabel),
              value: 'ta',
              groupValue: _language,
              onChanged: (v) => setState(() => _language = v ?? 'ta'),
            ),
          ],
        ),
      );

  Widget _locationPage(AppStrings s) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(s.chooseLocation,
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(s.locationExplain),
          const SizedBox(height: 20),
          const LocationPicker(compact: true),
        ],
      );

  Widget _permissionsPage(AppStrings s) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(s.permissionsTitle,
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          MosaicCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.requestNotifications,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(s.notifExplain),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () async {
                    await NotificationService.instance.requestPermission();
                    await AlarmChannel().requestNotifications();
                  },
                  child: Text(s.requestNotifications),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          MosaicCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.requestExact,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(s.exactExplain),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () =>
                      AlarmChannel().openExactAlarmSettings(),
                  child: Text(s.requestExact),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(s.batteryNote, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}

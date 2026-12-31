import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/db/database_provider.dart';
import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/notes/presentation/note_editor_screen.dart';
import 'features/notes/presentation/notes_screen.dart';
import 'features/notes/presentation/trash_screen.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/planner/presentation/planner_screen.dart';
import 'features/prayer/presentation/prayer_alarms_screen.dart';
import 'features/prayer/presentation/prayer_screen.dart';
import 'features/prayer/presentation/prayer_settings_screen.dart';
import 'features/settings/presentation/battery_guide_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'shared/widgets/glass_shell.dart';

class _RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(userPreferencesProvider, (_, __) => refresh.refresh());
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    refreshListenable: refresh,
    initialLocation: '/home',
    redirect: (context, state) {
      final prefs = ref.read(userPreferencesProvider).value;
      if (prefs == null) return null; // still loading: don't bounce
      final onboarded = prefs.onboarded;
      final atOnboarding = state.matchedLocation == '/onboarding';
      if (!onboarded && !atOnboarding) return '/onboarding';
      if (onboarded && atOnboarding) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          final s = AppStrings(Localizations.localeOf(context).languageCode == 'ta');
          return GlassShell(
            navigationShell: navigationShell,
            labels: [s.home, s.prayer, s.planner, s.notes],
          );
        },
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/prayer',
              builder: (context, state) => const PrayerScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/planner',
              builder: (context, state) => const PlannerScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/notes',
              builder: (context, state) => const NotesScreen(),
              routes: [
                GoRoute(
                  path: 'trash',
                  builder: (context, state) => const TrashScreen(),
                ),
                GoRoute(
                  path: ':id',
                  builder: (context, state) => NoteEditorScreen(
                    noteId: int.parse(state.pathParameters['id']!),
                  ),
                ),
              ],
            ),
          ]),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'prayer',
            builder: (context, state) => const PrayerSettingsScreen(),
          ),
          GoRoute(
            path: 'prayer-alarms',
            builder: (context, state) => const PrayerAlarmsScreen(),
          ),
          GoRoute(
            path: 'battery-guide',
            builder: (context, state) => const BatteryGuideScreen(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class MosaicApp extends ConsumerWidget {
  const MosaicApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPreferencesProvider).value;
    final tamil = prefs?.language == 'ta';
    final themeMode = switch (prefs?.themeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return MaterialApp.router(
      title: 'Mosaic',
      debugShowCheckedModeBanner: false,
      locale: Locale(tamil ? 'ta' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ta')],
      themeMode: themeMode,
      theme: buildTheme(
        brightness: Brightness.light,
        seed: SpaceColors.homeSeed,
        tamil: tamil,
      ),
      darkTheme: buildTheme(
        brightness: Brightness.dark,
        seed: SpaceColors.homeSeed,
        tamil: tamil,
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}

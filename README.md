# Mosaic

**Your Life. Beautifully Organized.** — Made by Sayyaf.

Offline-first Android personal companion: daily planning, notes, and Islamic
prayer routines. Flutter + Riverpod + GoRouter + Drift/SQLite. **No network
calls, no analytics, no accounts.** Works fully in airplane mode.

## ⚠️ Verification status (read first)

This project was authored in an Android/Termux environment with **no Flutter
SDK** (there is no official arm64-Linux Flutter build). Therefore:

- ✅ **Verified here:** pure-Dart logic tests (prayer next/current incl.
  after-Isha → tomorrow's Fajr, Hijri conversion, recurrence, alarm-id
  stability) and Drift schema tests (v1 open, unique constraints) —
  **18 tests passed** with plain Dart (`dart test`) in a scratch harness.
- ✅ **Drift codegen run here:** `app_database.g.dart` was generated with
  `build_runner` and is committed.
- ❌ **NOT run here:** `flutter analyze`, `flutter test` (widget/unit),
  `flutter build`. The first thing to do on a dev machine is below.
- ❌ **Manual alarm checklist: not run** (needs a real device). Unchecked
  items are at the bottom of this file — do not claim alarms are reliable
  until they pass.

APIs were pinned to versions whose signatures were checked against their
published sources: `adhan ^1.0.0`, `flutter_local_notifications ^17.2.3`,
`drift ^2.26.0`, `go_router ^14`, `flutter_riverpod ^2.6`.

## Build (dev machine)

Requires Flutter `>= 3.33.0` with Android SDK, JDK 17.

```bash
flutter pub get
flutter analyze
flutter test
flutter run            # or: flutter build apk --release
```

If the schema changes: `dart run build_runner build --delete-conflicting-outputs`
regenerates `lib/core/db/app_database.g.dart` (safe to skip otherwise).

The Gradle wrapper (jar + scripts, Gradle 8.10.2) is included. If your
Flutter's templates expect different AGP/Kotlin versions than
`android/settings.gradle.kts` (AGP 8.7.3 / Kotlin 1.8.22), regenerate the
scaffolding in a staging folder and copy over only the version files:

```bash
flutter create --project-name mosaic --platforms=android /tmp/mosaic_stage
cp /tmp/mosaic_stage/android/settings.gradle.kts android/
cp /tmp/mosaic_stage/android/gradle/wrapper/gradle-wrapper.properties android/gradle/wrapper/
cp /tmp/mosaic_stage/android/gradle/wrapper/gradle-wrapper.jar android/gradle/wrapper/
# then re-check minSdk = 26 in android/app/build.gradle.kts
```

Release signing is wired to the debug key as a TODO in
`android/app/build.gradle.kts` — replace before Play upload.
The launcher icon is a placeholder PNG — replace with real artwork.

## Architecture

Feature-based, clean layers (`data / domain / presentation` per feature):

```
lib/
  main.dart                  DB open, notifications init, start-up reschedule
  app.dart                   GoRouter (StatefulShellRoute, onboarding redirect), themes
  core/
    theme/app_theme.dart     Space colours, radius 20, Tamil line-height ≥1.5
    l10n/app_strings.dart    EN/TA strings (single source, no hardcoding in widgets)
    db/                      Drift schema v1 + generated code + providers
    data/quotes.dart         Local daily reflections, each with source reference
    notifications/           Task-reminder scheduling (flutter_local_notifications)
    utils/hijri.dart         Tabular Hijri conversion (pure Dart)
  features/
    home/                    Greeting, Hijri (toggle), next prayer, top-3 tasks, quick note, quote
    prayer/
      domain/                prayer_core (pure), adhan engine wrapper, offline city list
      data/                  alarm channel (Kotlin bridge), 7-day scheduler, repos
      presentation/          Prayer screen, alarm sheet, prayer alarms, settings, battery guide
    planner/                 Tasks CRUD, Today/Upcoming/Completed, recurrence, reminders
    notes/                   CRUD, search, 2s auto-save, undo, trash (30 days)
    settings/                Appearance/Prayer/Notifications/Data/About + JSON backup
    onboarding/              3 screens: language → location → permissions (skippable)
  shared/widgets/            Glass bottom-nav shell, cards, empty states
android/.../kotlin/com/sayyaf/mosaic/
  MainActivity.kt            MethodChannel: scheduling, exact-alarm/settings intents,
                             system ringtone picker, SAF custom-tone copy
  AlarmScheduler.kt          setExactAndAllowWhileIdle, stable ids, boot reschedule
  AlarmReceiver.kt           Starts service; +24h safety-net alarm (id+10)
  AlarmService.kt            Foreground mediaPlayback service, MediaPlayer USAGE_ALARM,
                             loop/stop/snooze(10m default), vibration, wake lock
  BootReceiver.kt            BOOT_COMPLETED / MY_PACKAGE_REPLACED / TIMEZONE / DATE_CHANGED
assets/
  tones/*.wav                4 bundled offline tones (also in res/raw for native playback)
  fonts/                     Inter + Noto Sans Tamil (static weights, OFL)
```

## Prayer alarms — how they work

- Schedule with `AlarmManager.setExactAndAllowWhileIdle`; stable id per
  prayer per day (`100000 + epochDay*10 + prayerIndex`) → no duplicates.
  Dart schedules a rolling **7-day window** and mirrors the plan into
  SharedPreferences; `BootReceiver` reschedules natively after reboot,
  app update, timezone or date change.
- Playback: foreground service (`mediaPlayback`), `MediaPlayer` with
  `AudioAttributes.USAGE_ALARM` → rings **even on silent**, volume follows
  the system alarm volume. Loop, Stop/Snooze notification actions,
  vibration, partial wake lock. The notification channel has **no sound**
  set (Android 8+ can't change it later — the service plays the tone).
- Tones: (a) system picker (`ACTION_RINGTONE_PICKER`, TYPE_ALARM),
  (b) 4 bundled WAVs, (c) custom file via Storage Access Framework —
  copied into app storage, so deleting the original doesn't break it.
  Per prayer: enabled, tone, vibrate, snooze length, reminder offset
  (on time / 5 / 10 / 15 min before), 5-second Test button.
- Permissions: `POST_NOTIFICATIONS` (requested after explanation),
  `SCHEDULE_EXACT_ALARM` via the system "Alarms & reminders" screen
  (never `USE_EXACT_ALARM`), `RECEIVE_BOOT_COMPLETED`, foreground-service
  permissions, `VIBRATE`, optional `USE_FULL_SCREEN_INTENT`.
  **Not** requested: battery-optimisation exemption (Play policy) —
  use the in-app battery guide (Xiaomi/Oppo/Vivo/Samsung steps) instead —
  and no Notification Listener access, ever.
- If exact-alarm permission is denied, a single status card on the Prayer
  screen links to system settings; the app never re-prompts on its own
  and falls back to inexact `setAndAllowWhileIdle` alarms.
- Exact delivery is **not guaranteed**: OEM battery killers can delay
  alarms despite the guide. Don't promise otherwise in store listings.

## Data

Drift/SQLite v1: `tasks`, `notes`, `tags`, `prayer_settings`,
`prayer_completions` (unique prayer+date), `alarm_settings`,
`user_preferences`. Every table has `created_at`/`updated_at`; indexes on
query columns; migrations must never drop data (see `app_database.dart`).
Settings → Data exports/imports a local JSON backup (confirm first);
"Delete all data" requires double confirmation.

## Honest limitations / approximations

- **Hijri dates** use the tabular (arithmetic) calendar — may differ by a
  day from observational calendars. Verified anchor: 1 Ramadan 1445 =
  2024-03-11.
- Prayer times are calculated estimates (adhan library) and may differ
  from local mosques — the app says so on the Prayer screen. Per-prayer
  ±30 min adjustments are provided to match local times.
- The native next-day safety-net alarm in `AlarmReceiver` is +24h and can
  drift by an hour across DST; Dart overwrites it with the exact time on
  the next app open/refresh.
- Tamil translations are best-effort UI translations — have a native
  speaker review before release, especially religious quote translations
  (sources are cited for every quote).
- Newest Flutter may show deprecation infos for `RadioListTile`
  `groupValue` — warnings only, migration to `RadioGroup` is future work.

## Explicitly NOT built (MVP placeholders for later)

Goals, Habits, Insights, optional local AI, Islamic content bank, Qibla,
Tasbih, home-screen widgets, cloud sync, Ramadan mode. The Settings →
About card lists them as "Later" so the boundary is visible to users.

## Manual alarm checklist (real device — run and report each)

1. ☐ Phone on silent: does the Fajr alarm ring?
2. ☐ After a phone reboot: is the alarm still scheduled and does it ring?
3. ☐ Permission denied: does the settings button appear, and does the app
   avoid re-prompting?
4. ☐ After changing the tone: does the next alarm use the new tone?
5. ☐ On Xiaomi/Oppo/Vivo/Samsung, following the battery guide: does the
   alarm fire on time?

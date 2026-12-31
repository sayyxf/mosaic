<div align="center">

# 🕌 Mosaic

### Your Life. Beautifully Organized.

**Offline-first Android companion for daily planning, notes, and Islamic prayer routines.**

English · தமிழ் UI included — works 100% offline, no accounts, no tracking.

[![Flutter](https://img.shields.io/badge/Flutter-3.33%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/Android-8.0%2B-3DDC84?logo=android&logoColor=white)](https://www.android.com)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Offline](https://img.shields.io/badge/100%25-Offline-blue)](#)
[![GitHub Release](https://img.shields.io/github/v/release/sayyxf/mosaic?label=Download%20APK)](https://github.com/sayyxf/mosaic/releases)

**[⬇ Download the APK](https://github.com/sayyxf/mosaic/releases)** · [Features](#-features) · [Build from source](#-build-from-source) · [Prayer alarms](#-prayer-alarms--how-they-work) · [Contributing](#-contributing)

</div>

---

## ✨ Features

| Space | Highlights |
|---|---|
| 🏠 **Home** | Time-aware greeting, Gregorian + Hijri date (tabular, toggleable), next-prayer countdown, today's top-3 tasks, quick-note button, daily reflection with source reference |
| 🕌 **Prayer** | Offline prayer times (adhan engine), 12 calculation methods, Standard/Hanafi Asr, per-prayer ±30 min adjustments, live countdown (correctly rolls to tomorrow's Fajr after Isha), manual completion checkboxes, weekly completion chart |
| ⏰ **Prayer alarms** | Independent per-prayer alarms with system / bundled / custom tones, vibration, snooze, reminder offsets (0/5/10/15 min), 5-second test — rings **even on silent** via the alarm audio stream |
| 📋 **Planner** | Tasks with priority, due date/time, duration and notes; Today / Upcoming / Completed; daily & weekly recurrence without duplicates; reminders 5–60 min before |
| 📝 **Notes** | Pin, favourite, comma tags, full-text search, auto-save every 2 seconds, 5-second undo, 30-day trash |
| ⚙️ **Settings** | Light/dark/system theme, English/தமிழ், location (GPS or offline city list), calculation & Asr methods, alarm tones, OEM battery guide, JSON export/import, double-confirmed wipe |

**Design:** minimal, one accent per screen (Home warm neutral · Prayer mint ·
Planner soft blue · Notes lavender), glass only on the bottom navigation,
bottom sheets and the prayer countdown, 20px card radius, Inter + Noto Sans
Tamil, 48dp touch targets, text scaling to 200%.

## 📥 Download

Get the latest APK from **[GitHub Releases](https://github.com/sayyxf/mosaic/releases)**
(`app-release.apk`, ~30 MB) and install it directly on Android 8+.
No Play Store, no account, no network permission is ever used beyond
on-device GPS (optional) — every feature works in airplane mode.

> ⚠️ Exact alarm delivery is never guaranteed: some manufacturers'
> battery savers (Xiaomi, Oppo, Vivo, Samsung) can delay alarms.
> Follow the in-app **Battery guide** once after installing.

## 🛠️ Build from source

**Requirements:** Flutter ≥ 3.33, JDK 17, Android SDK.

```bash
git clone https://github.com/sayyxf/mosaic.git
cd mosaic
flutter pub get
flutter analyze
flutter test
flutter run            # device/emulator
flutter build apk --release
```

- **CI build:** every push to `main` builds the APK via GitHub Actions
  ([`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml)) —
  download it from the run's artifacts, no local Flutter needed.
- **Tagged release:** push a tag like `v1.0.0` and
  [`release.yml`](.github/workflows/release.yml) builds the APK and
  publishes a GitHub Release automatically.
- **Drift codegen:** `lib/core/db/app_database.g.dart` is committed; after
  editing the schema run
  `dart run build_runner build --delete-conflicting-outputs`.
- If the bundled Gradle plugin versions disagree with your Flutter,
  regenerate scaffolding (`flutter create --platforms=android <tmp>`)
  and copy its `settings.gradle.kts` / wrapper files over (see git history).

## ⏰ Prayer alarms — how they work

```mermaid
flowchart LR
    A[Dart scheduler<br/>7-day rolling window] -->|MethodChannel| B[AlarmManager<br/>setExactAndAllowWhileIdle]
    B --> C[AlarmReceiver]
    C --> D[AlarmService<br/>foreground · mediaPlayback]
    D --> E[MediaPlayer<br/>USAGE_ALARM · loops]
    D --> F[Vibration +<br/>Stop / Snooze actions]
    G[BootReceiver<br/>boot · update · timezone · date] -.->|SharedPreferences mirror| B
```

- Stable alarm ID per prayer per day → re-scheduling never duplicates.
- Playback through the **alarm stream**: sounds even on silent, volume
  follows the system alarm volume; the notification channel itself has no
  sound (Android 8+ cannot change channel sounds later).
- Tones: Android system alarm picker, 4 bundled offline WAVs, or your own
  audio file via the Storage Access Framework — copied into app storage,
  so it keeps working if the original is deleted.
- Permissions are explained before being requested; the exact-alarm
  permission opens the system *Alarms & reminders* screen. **Never**
  requested: battery-optimisation exemption (Play policy) and
  Notification Listener access.

## 🧱 Architecture

Feature-based with clean layers (`data / domain / presentation`):

```mermaid
flowchart TB
    UI[Presentation<br/>Riverpod widgets] --> DOM[Domain<br/>pure logic]
    UI --> DATA[Data<br/>repos · MethodChannel]
    DOM --> DATA
    DATA --> DB[(Drift / SQLite)]
    DATA --> NAT[Native Kotlin<br/>alarms · permissions]
```

| Layer | Choice |
|---|---|
| UI / State | Flutter, Riverpod, GoRouter (StatefulShellRoute) |
| Local data | Drift (SQLite) v1 — versioned, never-drop-data migrations |
| Prayer times | `adhan` (offline astronomical calculation) |
| Notifications | `flutter_local_notifications` (task reminders) |
| Alarms | Native Kotlin: AlarmManager + foreground service + boot receiver |
| Location | `geolocator` (on-device only) or built-in offline city list |

## 📂 Project structure

```
lib/
  main.dart · app.dart        entry point, router, theming
  core/                       theme, EN/TA strings, Drift DB, Hijri, quotes
  features/
    home/                     dashboard
    prayer/                   engine, alarms, settings, battery guide
    planner/                  tasks + recurrence
    notes/                    notes + trash
    settings/                 appearance, prayer, notifications, data, about
    onboarding/               language → location → permissions
  shared/widgets/             glass navigation shell, cards, empty states
android/.../kotlin/com/sayyaf/mosaic/
  MainActivity · AlarmScheduler · AlarmReceiver · AlarmService · BootReceiver
assets/tones/ · assets/fonts/ bundled tones; Inter + Noto Sans Tamil
test/                         prayer core, Hijri, recurrence, Drift, widget tests
```

## 🧪 Testing

```bash
flutter test
```

Unit tests cover next/current prayer logic (including after-Isha →
tomorrow's Fajr), adjustment clamping, alarm-ID stability, recurrence
(incl. duplicate prevention), Hijri anchors (1 Ramadan 1445 = 2024-03-11)
and Drift schema constraints; widget tests cover onboarding/navigation.

**Manual alarm checklist** (real device — please run and report):

1. ☐ Phone on silent: does the Fajr alarm ring?
2. ☐ After reboot: still scheduled and rings?
3. ☐ Permission denied: settings button appears, no re-prompting?
4. ☐ After changing tone: next alarm uses the new tone?
5. ☐ Xiaomi/Oppo/Vivo/Samsung + battery guide: fires on time?

## ⚠️ Honest limitations

- Prayer times are **calculated estimates** and may differ from local
  mosques (the app says so on-screen; use ±30 min adjustments to match).
- Hijri dates use the tabular calendar — may differ ±1 day from
  observational calendars.
- A native +24h safety-net alarm reschedules tomorrow's prayer; across
  DST it can drift by an hour until the app next refreshes exact times.
- Tamil UI and quote translations are best-effort — native-speaker review
  welcome (every quote carries its Qur'an/Hadith source).
- Release signing currently uses the debug key (replace before any store
  upload); launcher icon is a placeholder.

## 🗺️ Roadmap (not in MVP)

Goals · Habits · Insights · optional on-device AI · verified Islamic
content bank · Qibla · Tasbih · home-screen widgets · encrypted cloud
sync · Ramadan mode. Listed as “Later” in Settings → About so the
boundary stays honest.

## 🤝 Contributing

Issues and pull requests are welcome.

1. Fork → branch → `flutter analyze && flutter test`
2. Keep features offline-first; no network calls, no analytics.
3. Religious text must ship with its source reference — never invent verses.

## 📄 License

MIT — see [LICENSE](LICENSE). Free to use, modify and distribute.

---

<div align="center">

**Mosaic** — Your Life. Beautifully Organized.

Made by **Sayyaf** · [github.com/sayyxf](https://github.com/sayyxf)

</div>

/// Pure prayer-time logic. No Flutter / adhan imports here so it can be
/// unit-tested with plain Dart.

enum PrayerName { fajr, dhuhr, asr, maghrib, isha }

extension PrayerNameX on PrayerName {
  /// Stable id fragment, also used to build alarm request codes.
  int get index1 => index + 1;

  String get storageKey => name;
}

PrayerName prayerNameFromKey(String key) =>
    PrayerName.values.firstWhere((p) => p.storageKey == key,
        orElse: () => PrayerName.fajr);

class PrayerTimeEntry {
  const PrayerTimeEntry(this.prayer, this.time);
  final PrayerName prayer;
  final DateTime time;

  PrayerTimeEntry adjusted(int minutes) =>
      PrayerTimeEntry(prayer, time.add(Duration(minutes: minutes)));
}

/// Clamps a manual per-prayer adjustment to the allowed -30..+30 minutes.
int clampAdjustment(int minutes) => minutes.clamp(-30, 30);

class NextPrayerResult {
  const NextPrayerResult({
    required this.entry,
    required this.isTomorrowFajr,
    required this.prayerToday,
    required this.now,
  });

  /// The next prayer (today, or tomorrow's Fajr after Isha).
  final PrayerTimeEntry entry;

  /// True when [entry] belongs to tomorrow (after Isha).
  final bool isTomorrowFajr;

  /// Today's five entries, in order.
  final List<PrayerTimeEntry> prayerToday;

  /// Reference instant used for current/next calculation.
  final DateTime now;

  /// Prayer that is current at [now] (last one that has passed), or null before Fajr.
  PrayerName? get currentPrayer {
    PrayerName? current;
    for (final e in prayerToday) {
      if (!e.time.isAfter(now)) current = e.prayer;
    }
    return current;
  }

  Duration countdownFrom(DateTime now) => entry.time.difference(now);
}

/// Computes current/next prayer from today's times plus tomorrow's Fajr.
/// After Isha the next prayer is tomorrow's Fajr — never "today minus".
NextPrayerResult computeNextPrayer({
  required DateTime now,
  required List<PrayerTimeEntry> today,
  required DateTime tomorrowFajr,
}) {
  final sorted = [...today]..sort((a, b) => a.time.compareTo(b.time));
  for (final e in sorted) {
    if (e.time.isAfter(now)) {
      return NextPrayerResult(
          entry: e, isTomorrowFajr: false, prayerToday: sorted, now: now);
    }
  }
  return NextPrayerResult(
    entry: PrayerTimeEntry(PrayerName.fajr, tomorrowFajr),
    isTomorrowFajr: true,
    prayerToday: sorted,
    now: now,
  );
}

/// "02:14:33" style countdown text.
String formatCountdown(Duration d) {
  if (d.isNegative) return '00:00:00';
  final h = d.inHours.toString().padLeft(2, '0');
  final m = (d.inMinutes % 60).toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}

/// Default stable alarm id: unique per prayer per calendar day, so
/// re-scheduling the same day can never create duplicates.
int alarmIdFor(PrayerName prayer, DateTime day) {
  final epochDay = DateTime(day.year, day.month, day.day)
      .difference(DateTime(2020, 1, 1))
      .inDays;
  return 100000 + epochDay * 10 + prayer.index;
}

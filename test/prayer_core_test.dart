import 'package:flutter_test/flutter_test.dart';
import 'package:mosaic/features/prayer/domain/prayer_core.dart';

List<PrayerTimeEntry> _today() => [
      PrayerTimeEntry(PrayerName.fajr, DateTime(2026, 1, 10, 5, 30)),
      PrayerTimeEntry(PrayerName.dhuhr, DateTime(2026, 1, 10, 12, 15)),
      PrayerTimeEntry(PrayerName.asr, DateTime(2026, 1, 10, 15, 30)),
      PrayerTimeEntry(PrayerName.maghrib, DateTime(2026, 1, 10, 18, 5)),
      PrayerTimeEntry(PrayerName.isha, DateTime(2026, 1, 10, 19, 30)),
    ];

void main() {
  test('next prayer before Fajr is Fajr today', () {
    final r = computeNextPrayer(
      now: DateTime(2026, 1, 10, 4, 0),
      today: _today(),
      tomorrowFajr: DateTime(2026, 1, 11, 5, 31),
    );
    expect(r.entry.prayer, PrayerName.fajr);
    expect(r.isTomorrowFajr, isFalse);
  });

  test('after Isha, next prayer is tomorrow Fajr', () {
    final r = computeNextPrayer(
      now: DateTime(2026, 1, 10, 20, 0),
      today: _today(),
      tomorrowFajr: DateTime(2026, 1, 11, 5, 31),
    );
    expect(r.entry.prayer, PrayerName.fajr);
    expect(r.isTomorrowFajr, isTrue);
    expect(r.entry.time, DateTime(2026, 1, 11, 5, 31));
  });

  test('midday: current=Dhuhr, next=Asr', () {
    final r = computeNextPrayer(
      now: DateTime(2026, 1, 10, 13, 0),
      today: _today(),
      tomorrowFajr: DateTime(2026, 1, 11, 5, 31),
    );
    expect(r.entry.prayer, PrayerName.asr);
    expect(r.currentPrayer, PrayerName.dhuhr);
  });

  test('adjustment clamp -30..30', () {
    expect(clampAdjustment(-45), -30);
    expect(clampAdjustment(99), 30);
    expect(clampAdjustment(5), 5);
  });

  test('countdown formatting', () {
    expect(formatCountdown(const Duration(hours: 2, minutes: 14, seconds: 33)),
        '02:14:33');
    expect(formatCountdown(const Duration(seconds: -5)), '00:00:00');
  });

  test('alarm ids are stable per prayer per day and unique across days', () {
    final a = alarmIdFor(PrayerName.fajr, DateTime(2026, 1, 10));
    final b = alarmIdFor(PrayerName.fajr, DateTime(2026, 1, 10, 23, 59));
    final c = alarmIdFor(PrayerName.fajr, DateTime(2026, 1, 11));
    expect(a, b);
    expect(a, isNot(c));
    expect(c - a, 10); // next day safety-net arithmetic used by AlarmReceiver
  });
}

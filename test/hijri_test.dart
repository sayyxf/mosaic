import 'package:flutter_test/flutter_test.dart';
import 'package:mosaic/core/utils/hijri.dart';

void main() {
  test('1 Ramadan 1445 AH == 2024-03-11 (tabular anchor)', () {
    expect(hijriFromDate(DateTime(2024, 3, 11)), const HijriDate(1445, 9, 1));
  });

  test('2024-03-10 is 29 Sha‘ban 1445 (tabular calendar)', () {
    // Tabular Sha‘ban has 29 days; observational calendars may show 30
    // and start Ramadan a day later. The tabular anchor above is exact.
    expect(hijriFromDate(DateTime(2024, 3, 10)), const HijriDate(1445, 8, 29));
  });

  test('round-trip sanity: consecutive days increment', () {
    final a = hijriFromDate(DateTime(2026, 6, 26));
    final b = hijriFromDate(DateTime(2026, 6, 27));
    final sameMonthNextDay =
        (b.year == a.year && b.month == a.month && b.day == a.day + 1);
    final monthRollover = b.day == 1 &&
        ((b.month == a.month + 1 && b.year == a.year) ||
            (b.month == 1 && a.month == 12 && b.year == a.year + 1));
    expect(sameMonthNextDay || monthRollover, isTrue, reason: '$a -> $b');
  });
}

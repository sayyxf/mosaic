import 'package:flutter_test/flutter_test.dart';
import 'package:mosaic/features/planner/domain/recurrence.dart';

void main() {
  test('daily: next occurrence is tomorrow at same time', () {
    const rule = RecurrenceRule(Recurrence.daily);
    final anchor = DateTime(2026, 1, 10, 9, 30);
    final from = DateTime(2026, 1, 10, 10, 0);
    expect(rule.nextOccurrence(anchor, from), DateTime(2026, 1, 11, 9, 30));
  });

  test('daily: completed early still targets tomorrow, not today', () {
    const rule = RecurrenceRule(Recurrence.daily);
    final anchor = DateTime(2026, 1, 10, 9, 30);
    final from = DateTime(2026, 1, 10, 8, 0);
    expect(rule.nextOccurrence(anchor, from), DateTime(2026, 1, 10, 9, 30));
  });

  test('weekly Mon/Wed: from Tue noon -> Wed', () {
    // 2026-01-13 is a Tuesday; 2026-01-14 Wednesday.
    final anchor = DateTime(2026, 1, 12, 9, 0); // Monday
    const rule = RecurrenceRule(Recurrence.weekly, weekdays: {1, 3});
    final next = rule.nextOccurrence(anchor, DateTime(2026, 1, 13, 12, 0));
    expect(next, DateTime(2026, 1, 14, 9, 0));
    expect(next!.weekday, DateTime.wednesday);
  });

  test('weekly with no days defaults to anchor weekday', () {
    final anchor = DateTime(2026, 1, 12, 9, 0); // Monday
    const rule = RecurrenceRule(Recurrence.weekly);
    final next = rule.nextOccurrence(anchor, DateTime(2026, 1, 12, 10, 0));
    expect(next, DateTime(2026, 1, 19, 9, 0));
  });

  test('encode/decode round trip', () {
    const rule = RecurrenceRule(Recurrence.weekly, weekdays: {5, 1});
    final decoded = RecurrenceRule.decode(rule.encode());
    expect(decoded.kind, Recurrence.weekly);
    expect(decoded.weekdays, {1, 5});
    expect(RecurrenceRule.decode('none').kind, Recurrence.none);
  });

  test('occurrenceKey prevents duplicates', () {
    final d = DateTime(2026, 1, 10, 15, 45);
    expect(occurrenceKey(7, d), occurrenceKey(7, DateTime(2026, 1, 10, 1, 0)));
    expect(occurrenceKey(7, d), isNot(occurrenceKey(8, d)));
  });
}

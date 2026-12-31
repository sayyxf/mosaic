/// Pure recurrence logic for planner tasks (unit-testable).

enum Recurrence { none, daily, weekly }

/// Weekday values follow [DateTime.weekday]: Mon=1 .. Sun=7.
class RecurrenceRule {
  const RecurrenceRule(this.kind, {this.weekdays = const {}});
  final Recurrence kind;

  /// For weekly: set of DateTime.weekday values. Empty = same weekday.
  final Set<int> weekdays;

  bool get isRecurring => kind != Recurrence.none;

  /// Next occurrence strictly after [from], keeping the time of [anchor].
  DateTime? nextOccurrence(DateTime anchor, DateTime from) {
    if (!isRecurring) return null;
    switch (kind) {
      case Recurrence.daily:
        var next = DateTime(from.year, from.month, from.day, anchor.hour,
            anchor.minute, anchor.second);
        if (!next.isAfter(from)) next = next.add(const Duration(days: 1));
        return next;
      case Recurrence.weekly:
        final days = weekdays.isEmpty ? {anchor.weekday} : weekdays;
        for (var i = 1; i <= 7; i++) {
          final cand = DateTime(from.year, from.month, from.day, anchor.hour,
                  anchor.minute, anchor.second)
              .add(Duration(days: i));
          if (days.contains(cand.weekday)) return cand;
        }
        return null;
      case Recurrence.none:
        return null;
    }
  }

  String encode() => switch (kind) {
        Recurrence.none => 'none',
        Recurrence.daily => 'daily',
        Recurrence.weekly => 'weekly:${(weekdays.toList()..sort()).join(',')}',
      };

  static RecurrenceRule decode(String? raw) {
    if (raw == null || raw == 'none' || raw.isEmpty) {
      return const RecurrenceRule(Recurrence.none);
    }
    if (raw == 'daily') return const RecurrenceRule(Recurrence.daily);
    if (raw.startsWith('weekly:')) {
      final rest = raw.substring(7);
      final days = rest.isEmpty
          ? <int>{}
          : rest.split(',').map(int.parse).where((d) => d >= 1 && d <= 7).toSet();
      return RecurrenceRule(Recurrence.weekly, weekdays: days);
    }
    return const RecurrenceRule(Recurrence.none);
  }
}

/// Stable key preventing duplicate occurrences of a recurring task series.
String occurrenceKey(int seriesId, DateTime date) =>
    '$seriesId-${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

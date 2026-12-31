/// Tabular (Kuwaiti algorithm) Hijri conversion — pure Dart, offline.
/// Accuracy is within a day of observational calendars; labelled "approx."
/// in the UI is honest, but tabular dates match the standard arithmetic
/// calendar exactly (verified against 1 Ramadan 1445 = 2024-03-11).
class HijriDate {
  const HijriDate(this.year, this.month, this.day);
  final int year;
  final int month; // 1..12
  final int day;

  static const monthNamesEn = [
    'Muharram', 'Safar', 'Rabiʻ I', 'Rabiʻ II', 'Jumada I', 'Jumada II',
    'Rajab', 'Shaʻban', 'Ramadan', 'Shawwal', 'Dhuʻl-Qiʻdah', 'Dhuʻl-Hijjah',
  ];
  static const monthNamesTa = [
    'முஹர்ரம்', 'சஃபர்', 'ரபீஉல் அவ்வல்', 'ரபீஉல் ஆகிர்', 'ஜுமாதல் ஊலா',
    'ஜுமாதல் ஆகிரா', 'ரஜப்', 'ஷஃபான்', 'ரமலான்', 'ஷவ்வால்',
    'துல்-கஃதா', 'துல்-ஹிஜ்ஜா',
  ];

  String format({required bool tamil}) =>
      '${tamil ? monthNamesTa[month - 1] : monthNamesEn[month - 1]} $day, $year ${tamil ? 'ஆ.ஹி.' : 'AH'}';

  @override
  bool operator ==(Object other) =>
      other is HijriDate && year == other.year && month == other.month && day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}h';
}

/// Julian Day Number for a Gregorian date (at noon).
int gregorianToJdn(int y, int m, int d) {
  final a = (14 - m) ~/ 12;
  final yy = y + 4800 - a;
  final mm = m + 12 * a - 3;
  return d +
      ((153 * mm + 2) ~/ 5) +
      365 * yy +
      yy ~/ 4 -
      yy ~/ 100 +
      yy ~/ 400 -
      32045;
}

HijriDate hijriFromDate(DateTime date) {
  final jd = gregorianToJdn(date.year, date.month, date.day);
  return hijriFromJdn(jd);
}

HijriDate hijriFromJdn(int jd) {
  // Kuwaiti algorithm constants.
  const epochJdn = 1948439; // day before 1 Muharram 1 AH at noon reference
  var year = ((jd - epochJdn) * 30) ~/ 10631;
  if (year < 1) year = 1;

  int daysBeforeYear(int y) => ((y - 1) * 354) + (((3 + 11 * y) ~/ 30));

  // The initial estimate can be off by one year; normalize using the
  // exact tabular year boundaries before walking the months.
  while (jd - epochJdn - daysBeforeYear(year) < 1) {
    year--;
  }
  while (jd - epochJdn - daysBeforeYear(year + 1) >= 1) {
    year++;
  }

  var dayOfYear = jd - epochJdn - daysBeforeYear(year); // 1-based
  var month = 1;
  // Months alternate 30/29; Dhuʻl-Hijjah has 30 in leap years.
  while (true) {
    final leap = ((11 * year + 14) % 30) < 11;
    final monthLength = (month == 12)
        ? (leap ? 30 : 29)
        : (month.isOdd ? 30 : 29);
    if (dayOfYear <= monthLength) break;
    dayOfYear -= monthLength;
    month++;
  }
  return HijriDate(year, month, dayOfYear);
}

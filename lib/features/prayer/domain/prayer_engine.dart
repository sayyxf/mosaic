import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';

import 'prayer_core.dart';

/// Calculation methods offered to the user (adhan library keys).
class CalcMethodOption {
  const CalcMethodOption(this.key, this.labelEn, this.labelTa);
  final String key;
  final String labelEn;
  final String labelTa;
  String label(bool tamil) => tamil ? labelTa : labelEn;
}

const calcMethods = <CalcMethodOption>[
  CalcMethodOption('muslim_world_league', 'Muslim World League', 'முஸ்லிம் உலக லீக்'),
  CalcMethodOption('egyptian', 'Egyptian', 'எகிப்திய'),
  CalcMethodOption('karachi', 'Karachi', 'கராச்சி'),
  CalcMethodOption('umm_al_qura', 'Umm al-Qura (Makkah)', 'உம் அல்-குரா (மக்கா)'),
  CalcMethodOption('dubai', 'Dubai', 'துபாய்'),
  CalcMethodOption('qatar', 'Qatar', 'கத்தார்'),
  CalcMethodOption('kuwait', 'Kuwait', 'குவைத்'),
  CalcMethodOption('north_america', 'North America (ISNA)', 'வட அமெரிக்கா (ISNA)'),
  CalcMethodOption('singapore', 'Singapore', 'சிங்கப்பூர்'),
  CalcMethodOption('turkey', 'Turkey (Diyanet)', 'துருக்கி (Diyanet)'),
  CalcMethodOption('tehran', 'Tehran', 'டெஹ்ரான்'),
  CalcMethodOption('other', 'Other', 'பிற'),
];

CalcMethodOption calcMethodByKey(String key) => calcMethods.firstWhere(
      (m) => m.key == key,
      orElse: () => calcMethods.first,
    );

CalculationParameters parametersFor(String calcKey, String madhab) {
  final method = switch (calcKey) {
    'egyptian' => CalculationMethod.egyptian,
    'karachi' => CalculationMethod.karachi,
    'umm_al_qura' => CalculationMethod.umm_al_qura,
    'dubai' => CalculationMethod.dubai,
    'qatar' => CalculationMethod.qatar,
    'kuwait' => CalculationMethod.kuwait,
    'north_america' => CalculationMethod.north_america,
    'singapore' => CalculationMethod.singapore,
    'turkey' => CalculationMethod.turkey,
    'tehran' => CalculationMethod.tehran,
    'other' => CalculationMethod.other,
    _ => CalculationMethod.muslim_world_league,
  };
  final params = method.getParameters();
  params.madhab = madhab == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
  return params;
}

/// Computes the five prayer times for [date] using the offline adhan engine,
/// then applies the user's per-prayer minute adjustments.
List<PrayerTimeEntry> computePrayerTimes({
  required double lat,
  required double lng,
  required DateTime date,
  required String calcKey,
  required String madhab,
  required Map<PrayerName, int> adjustments,
}) {
  final params = parametersFor(calcKey, madhab);
  final times = PrayerTimes(
    Coordinates(lat, lng),
    DateComponents(date.year, date.month, date.day),
    params,
  );
  PrayerTimeEntry entry(PrayerName p, DateTime t) =>
      PrayerTimeEntry(p, t).adjusted(clampAdjustment(adjustments[p] ?? 0));
  return [
    entry(PrayerName.fajr, times.fajr),
    entry(PrayerName.dhuhr, times.dhuhr),
    entry(PrayerName.asr, times.asr),
    entry(PrayerName.maghrib, times.maghrib),
    entry(PrayerName.isha, times.isha),
  ];
}

/// Icon per prayer (presentation helper).
IconData prayerIcon(PrayerName p) => switch (p) {
      PrayerName.fajr => Icons.wb_twilight_outlined,
      PrayerName.dhuhr => Icons.wb_sunny_outlined,
      PrayerName.asr => Icons.wb_cloudy_outlined,
      PrayerName.maghrib => Icons.nights_stay_outlined,
      PrayerName.isha => Icons.dark_mode_outlined,
    };

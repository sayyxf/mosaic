import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../domain/cities.dart';

/// GPS (on-device only) or manual offline city entry.
class LocationPicker extends ConsumerWidget {
  const LocationPicker({super.key, this.compact = false});
  final bool compact;

  Future<void> _useGps(BuildContext context, WidgetRef ref) async {
    final s = context.strings;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(s.locationExplain)));
        }
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(s.locationExplain)));
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final db = ref.read(appDatabaseProvider);
      await updatePrayerSettings(
        db,
        PrayerSettingsRowsCompanion(
          latitude: Value(pos.latitude),
          longitude: Value(pos.longitude),
          cityName: const Value(null),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(s.locationExplain)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final settings = ref.watch(prayerSettingsProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!compact)
          Text(s.locationExplain, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 10),
        FilledButton.icon(
          icon: const Icon(Icons.my_location_outlined),
          label: Text(s.useGps),
          onPressed: () => _useGps(context, ref),
        ),
        const SizedBox(height: 12),
        Text(s.manualCity, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        DropdownButtonFormField<CityOption>(
          key: ValueKey(settings?.cityName ?? ''),
          initialValue: offlineCities.where((c) => c.name == settings?.cityName).firstOrNull,
          decoration: InputDecoration(
            labelText: s.city,
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final c in offlineCities)
              DropdownMenuItem(value: c, child: Text(c.name)),
          ],
          onChanged: (city) async {
            if (city == null) return;
            final db = ref.read(appDatabaseProvider);
            await updatePrayerSettings(
              db,
              PrayerSettingsRowsCompanion(
                latitude: Value(city.lat),
                longitude: Value(city.lng),
                cityName: Value(city.name),
              ),
            );
          },
        ),
        if (settings?.latitude != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              settings!.cityName ??
                  '${settings.latitude!.toStringAsFixed(4)}, ${settings.longitude!.toStringAsFixed(4)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

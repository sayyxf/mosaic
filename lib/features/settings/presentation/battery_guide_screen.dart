import 'package:flutter/material.dart';

import '../../../shared/widgets/common_widgets.dart';

/// Battery restriction guide (per spec: no REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).
class BatteryGuideScreen extends StatelessWidget {
  const BatteryGuideScreen({super.key});

  static const _guides = <(String, List<String>)>[
    (
      'Xiaomi / Redmi / Poco (MIUI)',
      [
        'Settings → Apps → Manage apps → Mosaic',
        'Turn on "Autostart"',
        'Battery saver → "No restrictions"',
        'Lock Mosaic from Recents (padlock icon)',
      ],
    ),
    (
      'Oppo / Realme (ColorOS)',
      [
        'Settings → Apps → App management → Mosaic',
        'Enable "Auto-launch" and "Background activity"',
        'Battery → "No restrictions" / allow background activity',
        'Add Mosaic to the startup manager allow-list',
      ],
    ),
    (
      'Vivo (Funtouch OS)',
      [
        'Settings → Battery → High background power usage → Mosaic → Allow',
        'Settings → Apps → Mosaic → enable "Auto-restart" / background activity',
        'i Manager → App manager → autostart → allow Mosaic',
      ],
    ),
    (
      'Samsung (One UI)',
      [
        'Settings → Battery → Background usage limits → Never sleeping apps → add Mosaic',
        'Settings → Apps → Mosaic → Battery → "Unrestricted"',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return Scaffold(
      appBar: AppBar(title: Text(s.batteryGuideTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.batteryGuideIntro),
          const SizedBox(height: 16),
          for (final (brand, steps) in _guides) ...[
            Text(brand, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            MosaicCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('${i + 1}. ${steps[i]}'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(s.batteryNote, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

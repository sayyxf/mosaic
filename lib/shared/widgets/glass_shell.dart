import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Bottom navigation with the glass effect (one of only three glass
/// surfaces in the app: bottom nav, bottom sheets, prayer countdown).
class GlassShell extends StatelessWidget {
  const GlassShell({super.key, required this.navigationShell, required this.labels});
  final StatefulNavigationShell navigationShell;
  final List<String> labels; // [home, prayer, planner, notes]

  static const _icons = [
    (icon: Icons.home_outlined, selected: Icons.home_rounded),
    (icon: Icons.mosque_outlined, selected: Icons.mosque_rounded),
    (icon: Icons.event_note_outlined, selected: Icons.event_note_rounded),
    (icon: Icons.sticky_note_2_outlined, selected: Icons.sticky_note_2_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: 0.72),
              border: Border(
                top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
              ),
            ),
            child: SafeArea(
              top: false,
              child: NavigationBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                height: 68,
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: (index) {
                  navigationShell.goBranch(
                    index,
                    initialLocation: index == navigationShell.currentIndex,
                  );
                },
                destinations: [
                  for (var i = 0; i < _icons.length; i++)
                    NavigationDestination(
                      icon: Icon(_icons[i].icon),
                      selectedIcon: Icon(_icons[i].selected),
                      label: labels[i],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

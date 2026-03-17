import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/map/presentation/location_search_sheet.dart';
import '../constants/app_colors.dart';

class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  // Map shell branch index → display tab index (skip Pin tab at display index 1)
  int get _displayIndex {
    final i = navigationShell.currentIndex;
    return i == 0 ? 0 : i + 1;
  }

  void _onTap(BuildContext context, int index) {
    if (index == 1) {
      // Pin tab — open location search sheet
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const LocationSearchSheet(),
      );
      return;
    }
    // Map display index → shell branch index (skip Pin at display 1)
    final shellIndex = index == 0 ? 0 : index - 1;
    navigationShell.goBranch(
      shellIndex,
      initialLocation: shellIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _displayIndex,
        onDestinationSelected: (index) => _onTap(context, index),
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.terracotta.withValues(alpha: 0.15),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map, color: AppColors.terracotta),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.push_pin_outlined),
            selectedIcon: Icon(Icons.push_pin, color: AppColors.terracotta),
            label: 'Pin',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people, color: AppColors.terracotta),
            label: 'Friends',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon:
                Icon(Icons.notifications, color: AppColors.terracotta),
            label: 'Alerts',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: AppColors.terracotta),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

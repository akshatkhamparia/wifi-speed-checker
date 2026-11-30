import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../explore/explore_view.dart';
import '../favorites/favorites_view.dart';
import '../home/home_view.dart';
import '../profile/profile_view.dart';
import '../speed_test/speed_test_view.dart';
import 'shell_controller.dart';

class ShellView extends GetView<ShellController> {
  const ShellView({super.key});

  static const _destinations = [
    NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
    NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Explore'),
    NavigationDestination(icon: Icon(Icons.speed_outlined), selectedIcon: Icon(Icons.speed), label: 'Test'),
    NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Saved'),
    NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
  ];

  Widget _page(AppTab tab) => switch (tab) {
    AppTab.home => const HomeView(),
    AppTab.explore => const ExploreView(),
    AppTab.test => const SpeedTestView(),
    AppTab.saved => const FavoritesView(),
    AppTab.profile => const ProfileView(),
  };

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final current = controller.current.value;
      return Scaffold(
        body: IndexedStack(
          index: current.index,
          children: [
            for (final tab in AppTab.values) controller.visited.contains(tab) ? _page(tab) : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: NavigationBar(
            selectedIndex: current.index,
            onDestinationSelected: (i) => controller.select(AppTab.values[i]),
            destinations: _destinations,
          ),
        ),
      );
    });
  }
}

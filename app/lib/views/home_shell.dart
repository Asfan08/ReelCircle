import 'package:flutter/material.dart';

import 'dashboard_screen.dart';
import 'parties_screen.dart';
import 'roulette_screen.dart';
import 'settings_screen.dart';
import 'watchlist_screen.dart';

/// Bottom navigation with the five main tabs. IndexedStack keeps each tab's
/// scroll position and state when switching.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onNavigate: _goTo),
      const WatchlistScreen(),
      const RouletteScreen(),
      const PartiesScreen(),
      const SettingsScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.video_library_outlined), selectedIcon: Icon(Icons.video_library), label: 'Watchlist'),
          NavigationDestination(icon: Icon(Icons.casino_outlined), selectedIcon: Icon(Icons.casino), label: 'Roulette'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'Parties'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Sync'),
        ],
      ),
    );
  }
}

/// Tab indexes, so screens can jump between tabs by name.
class Tabs {
  static const home = 0;
  static const watchlist = 1;
  static const roulette = 2;
  static const parties = 3;
  static const settings = 4;
}

import 'package:flutter/material.dart';
import 'package:kosfinder/screens/about_screen.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/screens/my_kos_screen.dart';

/// Kerangka navigasi utama dengan 3 tab: Jelajah, Kos Saya, dan About.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.supabaseError});

  final String? supabaseError;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(supabaseError: widget.supabaseError),
      MyKosScreen(supabaseError: widget.supabaseError),
      const AboutScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Jelajah',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Kos Saya',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_outline),
            selectedIcon: Icon(Icons.info),
            label: 'About',
          ),
        ],
      ),
    );
  }
}

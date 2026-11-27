import 'package:flutter/material.dart';
import 'package:kosfinder/screens/about_screen.dart';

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
      _ExplorePlaceholder(supabaseError: widget.supabaseError),
      const _TabPlaceholder(
        title: 'Kos Saya',
        icon: Icons.storefront_outlined,
        message: 'Halaman pengelolaan kos pemilik akan tersedia pada tahap berikutnya.',
      ),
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

class _ExplorePlaceholder extends StatelessWidget {
  const _ExplorePlaceholder({this.supabaseError});

  final String? supabaseError;

  @override
  Widget build(BuildContext context) {
    final hasError = supabaseError != null && supabaseError!.isNotEmpty;

    return _TabPlaceholder(
      title: 'Jelajah',
      icon: hasError ? Icons.cloud_off_outlined : Icons.explore_outlined,
      message: hasError
          ? 'Konfigurasi atau koneksi Supabase belum siap:\n$supabaseError'
          : 'Daftar kos akan ditampilkan di sini.',
    );
  }
}

class _TabPlaceholder extends StatelessWidget {
  const _TabPlaceholder({
    required this.title,
    required this.icon,
    required this.message,
  });

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

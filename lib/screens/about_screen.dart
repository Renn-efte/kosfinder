import 'package:flutter/material.dart';

/// Halaman informasi aplikasi dan identitas pengembang KosFinder.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String developerIdentity = '2415051073 - Derren Wardhana';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.home_work_outlined,
                  size: 64,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'KosFinder',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Aplikasi pencarian informasi kos dan pengelolaan ketersediaan kamar oleh pemilik kos.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: const Text('Pengembang'),
                    subtitle: const Text(developerIdentity),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

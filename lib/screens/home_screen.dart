import 'package:flutter/material.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/screens/detail_kos_screen.dart';
import 'package:kosfinder/widgets/kos_card.dart';
import 'package:provider/provider.dart';

/// Halaman Jelajah publik yang menampilkan daftar kos terbaru tanpa perlu login.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.supabaseError});

  final String? supabaseError;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    final hasConfigError =
        widget.supabaseError != null && widget.supabaseError!.isNotEmpty;
    if (!hasConfigError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<KosProvider>();
        if (provider.state == KosViewState.initial) {
          provider.loadAllKos();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final configError = widget.supabaseError;

    return Scaffold(
      appBar: AppBar(title: const Text('Jelajah')),
      body: configError != null && configError.isNotEmpty
          ? _StatusMessage(
              icon: Icons.cloud_off_outlined,
              message:
                  'Konfigurasi atau koneksi Supabase belum siap:\n$configError',
            )
          : Consumer<KosProvider>(
              builder: (context, provider, _) {
                switch (provider.state) {
                  case KosViewState.initial:
                  case KosViewState.loading:
                    return const Center(child: CircularProgressIndicator());
                  case KosViewState.error:
                    return _StatusMessage(
                      icon: Icons.cloud_off_outlined,
                      message:
                          provider.errorMessage ?? 'Gagal memuat data kos.',
                      actionLabel: 'Coba Lagi',
                      onAction: provider.loadAllKos,
                    );
                  case KosViewState.empty:
                    return _StatusMessage(
                      icon: Icons.home_work_outlined,
                      message: 'Belum ada data kos yang tersedia.',
                      actionLabel: 'Muat Ulang',
                      onAction: provider.loadAllKos,
                    );
                  case KosViewState.data:
                    return RefreshIndicator(
                      onRefresh: provider.loadAllKos,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: provider.kosList.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final kos = provider.kosList[index];
                          return KosCard(
                            kos: kos,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      DetailKosScreen(kosId: kos.id),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    );
                }
              },
            ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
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
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/utils/formatters.dart';
import 'package:provider/provider.dart';

/// Halaman detail kos yang menampilkan seluruh informasi inti dan kontak teks biasa.
class DetailKosScreen extends StatefulWidget {
  const DetailKosScreen({
    super.key,
    required this.kosId,
  });

  final String kosId;

  @override
  State<DetailKosScreen> createState() => _DetailKosScreenState();
}

class _DetailKosScreenState extends State<DetailKosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<KosProvider>().loadKosById(widget.kosId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kos')),
      body: Consumer<KosProvider>(
        builder: (context, provider, _) {
          switch (provider.detailState) {
            case KosViewState.initial:
            case KosViewState.loading:
              return const Center(child: CircularProgressIndicator());
            case KosViewState.error:
              return _DetailStatusView(
                icon: Icons.cloud_off_outlined,
                message:
                    provider.detailErrorMessage ?? 'Gagal memuat detail kos.',
                actionLabel: 'Coba Lagi',
                onAction: () => provider.loadKosById(widget.kosId),
              );
            case KosViewState.empty:
              return _DetailStatusView(
                icon: Icons.home_work_outlined,
                message:
                    provider.detailErrorMessage ?? 'Data kos tidak ditemukan.',
                actionLabel: 'Coba Lagi',
                onAction: () => provider.loadKosById(widget.kosId),
              );
            case KosViewState.data:
              final kos = provider.selectedKos;
              if (kos == null) {
                return _DetailStatusView(
                  icon: Icons.home_work_outlined,
                  message: 'Data kos tidak ditemukan.',
                  actionLabel: 'Coba Lagi',
                  onAction: () => provider.loadKosById(widget.kosId),
                );
              }
              return _DetailContent(kos: kos);
          }
        },
      ),
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.kos});

  final Kos kos;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPenuh = kos.isPenuh;
    final badgeBackground = isPenuh
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.primaryContainer;
    final badgeForeground = isPenuh
        ? theme.colorScheme.onErrorContainer
        : theme.colorScheme.onPrimaryContainer;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      kos.nama,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      formatStatusKamar(kos.kamarTersedia),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: badgeForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      kos.area,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${formatRupiah(kos.harga)} / bulan',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              _InfoSection(
                title: 'Alamat Lengkap',
                child: Text(
                  kos.alamat,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              const SizedBox(height: 16),
              _InfoSection(
                title: 'Fasilitas',
                child: kos.fasilitas.isEmpty
                    ? Text(
                        'Tidak ada fasilitas tercantum.',
                        style: theme.textTheme.bodyMedium,
                      )
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final fasilitas in kos.fasilitas)
                            Chip(label: Text(fasilitas)),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              _InfoSection(
                title: 'Nomor WhatsApp / Telepon',
                child: Text(
                  kos.kontak,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailStatusView extends StatelessWidget {
  const _DetailStatusView({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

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
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
